-- Base de données pour le projet IASANTE
CREATE DATABASE IF NOT EXISTS iasante_db;
USE iasante_db;

-- Table des utilisateurs (connexion/inscription)
CREATE TABLE IF NOT EXISTS users (
    id INT PRIMARY KEY AUTO_INCREMENT,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    role ENUM('Agent de santé', 'Administrateur', 'Chercheur', 'Public') DEFAULT 'Public',
    password_hash VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    last_login TIMESTAMP NULL,
    is_active BOOLEAN DEFAULT TRUE,
    INDEX idx_email (email),
    INDEX idx_role (role)
);

-- Table des préfectures (liste fixe de Guinée)
CREATE TABLE IF NOT EXISTS prefectures (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) UNIQUE NOT NULL,
    region VARCHAR(100),
    population INT,
    area_km2 DECIMAL(10,2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_region (region)
);

-- Table des centres de santé
CREATE TABLE IF NOT EXISTS health_centers (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    prefecture_id INT NOT NULL,
    type ENUM('Hôpital', 'Centre de santé', 'Poste de santé', 'Clinique', 'Dispensaire') NOT NULL,
    address TEXT NOT NULL,
    phone VARCHAR(20),
    email VARCHAR(255),
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    opening_time TIME DEFAULT '08:00:00',
    closing_time TIME DEFAULT '18:00:00',
    days_open VARCHAR(100) DEFAULT 'Lundi - Vendredi',
    services TEXT,
    notes TEXT,
    added_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (prefecture_id) REFERENCES prefectures(id),
    FOREIGN KEY (added_by) REFERENCES users(id),
    INDEX idx_prefecture (prefecture_id),
    INDEX idx_type (type),
    SPATIAL INDEX location_idx (latitude, longitude)
);

-- Table du personnel des centres de santé
CREATE TABLE IF NOT EXISTS health_center_personnel (
    id INT PRIMARY KEY AUTO_INCREMENT,
    health_center_id INT NOT NULL,
    name VARCHAR(255) NOT NULL,
    role VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    email VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (health_center_id) REFERENCES health_centers(id) ON DELETE CASCADE,
    INDEX idx_center (health_center_id)
);

-- Table des membres de l'équipe (chercheurs)
CREATE TABLE IF NOT EXISTS team_members (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    department VARCHAR(255),
    domain VARCHAR(255),
    role VARCHAR(100),
    contact VARCHAR(50),
    image_url VARCHAR(500),
    display_order INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_department (department)
);

-- Table des algorithmes IA
CREATE TABLE IF NOT EXISTS algorithms (
    id INT PRIMARY KEY AUTO_INCREMENT,
    slug VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    accuracy DECIMAL(5,2),
    icon VARCHAR(50),
    display_order INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_slug (slug)
);

-- Table des paramètres d'algorithmes
CREATE TABLE IF NOT EXISTS algorithm_parameters (
    id INT PRIMARY KEY AUTO_INCREMENT,
    algorithm_id INT NOT NULL,
    param_name VARCHAR(255) NOT NULL,
    param_value VARCHAR(255),
    param_type ENUM('number', 'select', 'text') DEFAULT 'text',
    min_value VARCHAR(50),
    max_value VARCHAR(50),
    step VARCHAR(50),
    options TEXT,
    display_order INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (algorithm_id) REFERENCES algorithms(id) ON DELETE CASCADE,
    UNIQUE KEY unique_param (algorithm_id, param_name),
    INDEX idx_algorithm (algorithm_id)
);

-- Table des prévisions des algorithmes
CREATE TABLE IF NOT EXISTS algorithm_predictions (
    id INT PRIMARY KEY AUTO_INCREMENT,
    algorithm_id INT NOT NULL,
    prediction_date DATE NOT NULL,
    day_offset INT NOT NULL,
    predicted_cases INT,
    risk_level ENUM('Faible', 'Moyen', 'Élevé'),
    confidence DECIMAL(5,2),
    generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (algorithm_id) REFERENCES algorithms(id) ON DELETE CASCADE,
    INDEX idx_algorithm_date (algorithm_id, prediction_date),
    INDEX idx_date (prediction_date)
);

-- Table des données épidémiologiques
CREATE TABLE IF NOT EXISTS epidemiological_data (
    id INT PRIMARY KEY AUTO_INCREMENT,
    prefecture_id INT,
    disease_type ENUM('Malaria', 'COVID-19', 'Choléra', 'Fièvre typhoïde', 'Dengue', 'Autre'),
    reported_date DATE NOT NULL,
    confirmed_cases INT DEFAULT 0,
    suspected_cases INT DEFAULT 0,
    recovered_cases INT DEFAULT 0,
    deaths INT DEFAULT 0,
    hospitalizations INT DEFAULT 0,
    source VARCHAR(255),
    notes TEXT,
    reported_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (prefecture_id) REFERENCES prefectures(id),
    FOREIGN KEY (reported_by) REFERENCES users(id),
    INDEX idx_date_disease (reported_date, disease_type),
    INDEX idx_prefecture (prefecture_id)
);

-- Table des contacts (messages du formulaire de contact)
CREATE TABLE IF NOT EXISTS contact_messages (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    subject VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    replied BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_email (email),
    INDEX idx_read (is_read)
);

-- Table des sessions utilisateur
CREATE TABLE IF NOT EXISTS user_sessions (
    id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    session_token VARCHAR(255) UNIQUE NOT NULL,
    ip_address VARCHAR(45),
    user_agent TEXT,
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_token (session_token),
    INDEX idx_user (user_id)
);

-- Table des logs d'activité
CREATE TABLE IF NOT EXISTS activity_logs (
    id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    activity_type VARCHAR(100) NOT NULL,
    description TEXT,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id),
    INDEX idx_user_activity (user_id, activity_type),
    INDEX idx_created (created_at)
);

-- Table des statistiques du site
CREATE TABLE IF NOT EXISTS site_statistics (
    id INT PRIMARY KEY AUTO_INCREMENT,
    statistic_date DATE UNIQUE NOT NULL,
    total_visitors INT DEFAULT 0,
    total_registrations INT DEFAULT 0,
    total_centers_added INT DEFAULT 0,
    total_predictions_generated INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_stat_date (statistic_date)
);

-- Table des facteurs de risque
CREATE TABLE IF NOT EXISTS risk_factors (
    id INT PRIMARY KEY AUTO_INCREMENT,
    prefecture_id INT NOT NULL,
    factor_name VARCHAR(255) NOT NULL,
    factor_value DECIMAL(5,2),
    factor_unit VARCHAR(50),
    measured_date DATE NOT NULL,
    source VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (prefecture_id) REFERENCES prefectures(id),
    INDEX idx_prefecture_factor (prefecture_id, factor_name),
    INDEX idx_date (measured_date)
);

-- Table des actualités/annonces
CREATE TABLE IF NOT EXISTS news (
    id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(255) NOT NULL,
    content TEXT NOT NULL,
    author_id INT,
    is_published BOOLEAN DEFAULT FALSE,
    published_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (author_id) REFERENCES users(id),
    INDEX idx_published (is_published, published_at)
);

-- Insertion des préfectures de Guinée
INSERT IGNORE INTO prefectures (name, region) VALUES
('Beyla', 'Nzérékoré'), ('Boffa', 'Boké'), ('Boké', 'Boké'), ('Conakry', 'Conakry'),
('Coyah', 'Kindia'), ('Dabola', 'Faranah'), ('Dalaba', 'Mamou'), ('Dinguiraye', 'Faranah'),
('Dubréka', 'Kindia'), ('Faranah', 'Faranah'), ('Forécariah', 'Kindia'), ('Fria', 'Boké'),
('Gaoual', 'Boké'), ('Guéckédou', 'Nzérékoré'), ('Kankan', 'Kankan'), ('Kérouané', 'Kankan'),
('Kindia', 'Kindia'), ('Kissidougou', 'Faranah'), ('Koubia', 'Labé'), ('Koundara', 'Boké'),
('Kouroussa', 'Kankan'), ('Labé', 'Labé'), ('Lélouma', 'Labé'), ('Lola', 'Nzérékoré'),
('Macenta', 'Nzérékoré'), ('Mali', 'Labé'), ('Mamou', 'Mamou'), ('Mandiana', 'Kankan'),
('Nzérékoré', 'Nzérékoré'), ('Pita', 'Mamou'), ('Siguiri', 'Kankan'), ('Télimélé', 'Kindia'),
('Tougué', 'Labé'), ('Yomou', 'Nzérékoré');

-- Insertion des membres de l'équipe par défaut
INSERT IGNORE INTO team_members (name, department, domain, role, contact, image_url, display_order) VALUES
('Dr. Siba KALIVOGUI', 'Mathématiques', 'Algèbre et géométrie', 'Conceptualisation', '620190686', 'images/ima9.jpeg', 1),
('Dr. W. Uriel L. AGUEMON', 'Mathématiques', 'Équations aux Dérivées Partielles', 'Coordonnateur', '626481076', 'images/ima14.jpeg', 2),
('M. Nouhan TRAORE', 'Mathématiques', 'Optimisation', 'Conceptualisation', '628907435', 'images/ima22.jpg', 3),
('Dr. Marcel S. BADIANE', 'Mathématiques', 'Probabilité et Statistique', 'Conceptualisation', '624603683', 'images/ima23.jpeg', 4),
('M. Saa Moussa TENGUIANO', 'Mathématiques', 'Statistique', 'Analyse', '621386262', 'images/ima24.jpg', 5),
('Dr. Bakary D. COULIBALY', 'Mathématiques', 'Probabilité et Statistique', 'Analyse', '612936758', 'images/ima0.jpg', 6);

-- Insertion des algorithmes par défaut
INSERT IGNORE INTO algorithms (slug, name, description, accuracy, icon, display_order) VALUES
('regression-logistique', 'Régression Logistique', 'Modèle de classification pour prédire le risque d''épidémie basé sur les données historiques', 89.00, 'fas fa-chart-line', 1),
('forets-aleatoires', 'Forêts Aléatoires', 'Ensemble d''arbres de décision pour la détection précoce des foyers épidémiques', 92.00, 'fas fa-tree', 2),
('xgboost', 'XGBoost', 'Algorithme de boosting gradient pour les prévisions temporelles épidémiologiques', 94.00, 'fas fa-chart-bar', 3),
('lstm', 'LSTM', 'Réseaux neuronaux pour l''analyse des séries temporelles des maladies infectieuses', 91.00, 'fas fa-network-wired', 4),
('deep-learning', 'Deep Learning', 'Réseaux neuronaux profonds pour la détection d''anomalies épidémiologiques', 93.00, 'fas fa-robot', 5),
('clustering', 'Clustering', 'Regroupement des zones géographiques selon le risque épidémique', 88.00, 'fas fa-sitemap', 6);

-- Insertion des paramètres par défaut pour les algorithmes
INSERT IGNORE INTO algorithm_parameters (algorithm_id, param_name, param_value, param_type, min_value, max_value, step, options, display_order) VALUES
-- Régression Logistique
(1, 'Taux d''apprentissage', '0.01', 'number', '0.001', '0.1', '0.001', NULL, 1),
(1, 'Nombre d''itérations', '1000', 'number', '100', '10000', '100', NULL, 2),
(1, 'Seuil de classification', '0.5', 'number', '0.1', '0.9', '0.05', NULL, 3),
(1, 'Régularisation L2', '0.1', 'number', '0.01', '1.0', '0.01', NULL, 4),
(1, 'Fonction d''activation', 'sigmoid', 'select', NULL, NULL, NULL, 'sigmoid,tanh,relu', 5);

-- Création d'un utilisateur administrateur par défaut (mot de passe: admin123)
INSERT IGNORE INTO users (first_name, last_name, email, phone, role, password_hash) VALUES
('Admin', 'IASANTE', 'admin@iasante.gn', '620000000', 'Administrateur', '$2y$10$YourHashedPasswordHere');

-- Insertion de quelques centres de santé par défaut
INSERT IGNORE INTO health_centers (name, prefecture_id, type, address, phone, latitude, longitude, services) VALUES
('Hôpital Régional de Kindia', (SELECT id FROM prefectures WHERE name='Kindia'), 'Hôpital', 'Centre-ville de Kindia, Rue principale', '624123456', 10.0569, -12.8651, 'Médecine générale, Chirurgie, Pédiatrie, Gynécologie, Urgences'),
('Centre de Santé de Madina', (SELECT id FROM prefectures WHERE name='Kindia'), 'Centre de santé', 'Madina, Kindia', '620234567', 10.0487, -12.8523, 'Consultations, Vaccination, Soins prénatals'),
('Hôpital Ignace Deen', (SELECT id FROM prefectures WHERE name='Conakry'), 'Hôpital', 'Conakry Centre, Commune de Kaloum', '624456789', 9.5116, -13.7122, 'Médecine générale, Chirurgie, Pédiatrie, Urgences');