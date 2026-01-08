<?php
require_once '../config.php';

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE');
header('Access-Control-Allow-Headers: Content-Type');

$db = new Database();
$conn = $db->getConnection();

if (!$conn) {
    jsonResponse(false, 'Erreur de connexion à la base de données');
}

$method = $_SERVER['REQUEST_METHOD'];

switch ($method) {
    case 'GET':
        getHealthCenters($conn);
        break;
    case 'POST':
        addHealthCenter($conn);
        break;
    case 'PUT':
        updateHealthCenter($conn);
        break;
    case 'DELETE':
        deleteHealthCenter($conn);
        break;
    default:
        jsonResponse(false, 'Méthode non autorisée');
}

function getHealthCenters($conn) {
    $prefecture = isset($_GET['prefecture']) ? sanitizeInput($_GET['prefecture']) : null;
    $type = isset($_GET['type']) ? sanitizeInput($_GET['type']) : null;
    $search = isset($_GET['search']) ? sanitizeInput($_GET['search']) : null;
    $page = isset($_GET['page']) ? intval($_GET['page']) : 1;
    $limit = isset($_GET['limit']) ? intval($_GET['limit']) : 10;
    $offset = ($page - 1) * $limit;

    $query = "SELECT hc.*, p.name as prefecture_name 
              FROM health_centers hc 
              JOIN prefectures p ON hc.prefecture_id = p.id 
              WHERE 1=1";
    
    $params = [];

    if ($prefecture) {
        $query .= " AND p.name = :prefecture";
        $params[':prefecture'] = $prefecture;
    }

    if ($type) {
        $query .= " AND hc.type = :type";
        $params[':type'] = $type;
    }

    if ($search) {
        $query .= " AND (hc.name LIKE :search OR hc.address LIKE :search OR hc.services LIKE :search)";
        $params[':search'] = "%$search%";
    }

    $query .= " ORDER BY hc.name LIMIT :limit OFFSET :offset";

    try {
        $stmt = $conn->prepare($query);
        
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value);
        }
        
        $stmt->bindValue(':limit', $limit, PDO::PARAM_INT);
        $stmt->bindValue(':offset', $offset, PDO::PARAM_INT);
        $stmt->execute();

        $centers = $stmt->fetchAll();

        // Récupérer le personnel pour chaque centre
        foreach ($centers as &$center) {
            $stmt2 = $conn->prepare("SELECT * FROM health_center_personnel WHERE health_center_id = :id");
            $stmt2->bindParam(':id', $center['id']);
            $stmt2->execute();
            $center['personnel'] = $stmt2->fetchAll();
        }

        // Compter le total pour la pagination
        $countQuery = str_replace("ORDER BY hc.name LIMIT :limit OFFSET :offset", "", $query);
        $countQuery = "SELECT COUNT(*) as total FROM ($countQuery) as subquery";
        $stmt3 = $conn->prepare($countQuery);
        
        foreach ($params as $key => $value) {
            $stmt3->bindValue($key, $value);
        }
        
        $stmt3->execute();
        $total = $stmt3->fetch()['total'];

        jsonResponse(true, 'Centres récupérés avec succès', [
            'centers' => $centers,
            'total' => $total,
            'page' => $page,
            'totalPages' => ceil($total / $limit)
        ]);
    } catch (PDOException $e) {
        jsonResponse(false, 'Erreur: ' . $e->getMessage());
    }
}

function addHealthCenter($conn) {
    $data = json_decode(file_get_contents('php://input'), true);

    if (!isset($data['name'], $data['prefecture_id'], $data['type'], $data['address'])) {
        jsonResponse(false, 'Données manquantes');
    }

    try {
        $conn->beginTransaction();

        // Insérer le centre de santé
        $query = "INSERT INTO health_centers (name, prefecture_id, type, address, phone, latitude, longitude, 
                  opening_time, closing_time, days_open, services, notes, added_by) 
                  VALUES (:name, :prefecture_id, :type, :address, :phone, :latitude, :longitude, 
                  :opening_time, :closing_time, :days_open, :services, :notes, :added_by)";
        
        $stmt = $conn->prepare($query);
        $stmt->execute([
            ':name' => sanitizeInput($data['name']),
            ':prefecture_id' => intval($data['prefecture_id']),
            ':type' => sanitizeInput($data['type']),
            ':address' => sanitizeInput($data['address']),
            ':phone' => isset($data['phone']) ? sanitizeInput($data['phone']) : null,
            ':latitude' => isset($data['latitude']) ? floatval($data['latitude']) : null,
            ':longitude' => isset($data['longitude']) ? floatval($data['longitude']) : null,
            ':opening_time' => isset($data['opening_time']) ? $data['opening_time'] : '08:00:00',
            ':closing_time' => isset($data['closing_time']) ? $data['closing_time'] : '18:00:00',
            ':days_open' => isset($data['days_open']) ? sanitizeInput($data['days_open']) : 'Lundi - Vendredi',
            ':services' => isset($data['services']) ? sanitizeInput($data['services']) : null,
            ':notes' => isset($data['notes']) ? sanitizeInput($data['notes']) : null,
            ':added_by' => isset($_SESSION['user_id']) ? $_SESSION['user_id'] : null
        ]);

        $centerId = $conn->lastInsertId();

        // Insérer le personnel si fourni
        if (isset($data['personnel']) && is_array($data['personnel'])) {
            $personnelQuery = "INSERT INTO health_center_personnel (health_center_id, name, role, phone) 
                               VALUES (:center_id, :name, :role, :phone)";
            $personnelStmt = $conn->prepare($personnelQuery);

            foreach ($data['personnel'] as $person) {
                if (!empty($person['name']) && !empty($person['role'])) {
                    $personnelStmt->execute([
                        ':center_id' => $centerId,
                        ':name' => sanitizeInput($person['name']),
                        ':role' => sanitizeInput($person['role']),
                        ':phone' => isset($person['phone']) ? sanitizeInput($person['phone']) : null
                    ]);
                }
            }
        }

        $conn->commit();
        jsonResponse(true, 'Centre de santé ajouté avec succès', ['id' => $centerId]);
    } catch (PDOException $e) {
        $conn->rollBack();
        jsonResponse(false, 'Erreur lors de l\'ajout: ' . $e->getMessage());
    }
}

function updateHealthCenter($conn) {
    $data = json_decode(file_get_contents('php://input'), true);

    if (!isset($data['id'])) {
        jsonResponse(false, 'ID manquant');
    }

    // Mise à jour similaire à addHealthCenter mais avec UPDATE
    // Implémentation similaire...
}

function deleteHealthCenter($conn) {
    $data = json_decode(file_get_contents('php://input'), true);

    if (!isset($data['id'])) {
        jsonResponse(false, 'ID manquant');
    }

    try {
        $query = "DELETE FROM health_centers WHERE id = :id";
        $stmt = $conn->prepare($query);
        $stmt->execute([':id' => intval($data['id'])]);
        
        jsonResponse(true, 'Centre de santé supprimé avec succès');
    } catch (PDOException $e) {
        jsonResponse(false, 'Erreur lors de la suppression: ' . $e->getMessage());
    }
}
?>