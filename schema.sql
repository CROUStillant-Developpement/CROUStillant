/***************************************************************
    *  CROUStillant - schema.sql
    *  Created by: CROUStillant Développement
    *  Created on: 13/11/2023
    *  Updated on: 12/07/2026
    *  Description: SQL database scheme for the CROUStillant project
***************************************************************/

-- Région
CREATE TABLE REGION(
    IDREG INT PRIMARY KEY,
    LIBELLE VARCHAR(255)
);


-- Type de restaurant
CREATE TABLE TYPE_RESTAURANT(
    IDTPR SERIAL PRIMARY KEY,
    LIBELLE VARCHAR(255)
);


-- Restaurant Image
CREATE TABLE RESTAURANT_IMAGE(
    IMAGE_URL VARCHAR(255) PRIMARY KEY,
    RAW_IMAGE BYTEA,
    DERNIERE_MODIFICATION TIMESTAMP
);


-- Restaurant
CREATE TABLE RESTAURANT(
    RID INT PRIMARY KEY,
    IDREG INT,
    IDTPR INT,
    NOM VARCHAR(255),
    ADRESSE VARCHAR(255),
    LATITUDE FLOAT,
    LONGITUDE FLOAT,
    HORAIRES VARCHAR(1000),
    JOURS_OUVERT CHAR(27),
    IMAGE_URL VARCHAR(255),
    EMAIL VARCHAR(255),
    TELEPHONE VARCHAR(14),
    ISPMR BOOLEAN,
    ZONE VARCHAR(255),
    PAIEMENT VARCHAR(1000),
    ACCES VARCHAR(500),
    OPENED BOOLEAN,
    AJOUT TIMESTAMP,
    MIS_A_JOUR TIMESTAMP,
    ACTIF BOOLEAN,
    FEED_ID INT UNIQUE,
    FEED_MENUS_HASH VARCHAR(64),
    CONSTRAINT FK_RESTAURANT_REGION FOREIGN KEY (IDREG) REFERENCES REGION(IDREG),
    CONSTRAINT FK_RESTAURANT_TYPE_RESTAURANT FOREIGN KEY (IDTPR) REFERENCES TYPE_RESTAURANT(IDTPR),
    CONSTRAINT FK_RESTAURANT_IMAGE FOREIGN KEY (IMAGE_URL) REFERENCES RESTAURANT_IMAGE(IMAGE_URL)
);


-- Paramètres (pour le BOT Discord)
CREATE TABLE PARAMETRES(
    GUILD_ID BIGINT,
    CHANNEL_ID BIGINT,
    MESSAGE_ID BIGINT,
    RID INT,
    THEME VARCHAR(100),
    REPAS VARCHAR(10),
    MODE VARCHAR(20) NOT NULL DEFAULT 'edition',
    NOTIFICATION VARCHAR(20),
    PING_ROLE_ID BIGINT,
    UPDATED TIMESTAMP,
    CONSTRAINT PK_PARAMETRES PRIMARY KEY (GUILD_ID, RID),
    CONSTRAINT FK_PARAMETRES_RESTAURANT FOREIGN KEY (RID) REFERENCES RESTAURANT(RID),
    CONSTRAINT CK_PARAMETRES_THEME CHECK (THEME IN ('light', 'dark', 'purple')),
    CONSTRAINT CK_PARAMETRES_REPAS CHECK (REPAS IN ('matin', 'midi', 'soir')),
    CONSTRAINT CK_PARAMETRES_MODE CHECK (MODE IN ('edition', 'nouveau_message')),
    CONSTRAINT CK_PARAMETRES_NOTIFICATION CHECK (NOTIFICATION IN ('nouveau', 'maj', 'repas'))
);


-- Type de log
CREATE TABLE TYPE_LOG(
    IDTPL INT PRIMARY KEY,
    LIBELLE VARCHAR(255)
);

-- Ajout des types de log
INSERT INTO TYPE_LOG (IDTPL, LIBELLE) VALUES
    (1, 'Menu ajouté'),
    (2, 'Menu mis à jour'),
    (3, 'Erreur lors de la mise à jour du menu'),
    (4, 'Impossible de modifier le menu'),
    (5, 'Paramètres modifiés'),
    (6, 'Paramètres supprimés'),
    (7, 'Suppression automatique des paramètres'),
    (8, 'Serveur ajouté'),
    (9, 'Serveur supprimé'),
    (10, 'Menu inchangé');


-- Logs des serveurs Discord
CREATE TABLE LOGS(
    GUILD_ID BIGINT,
    IDTPL INT,
    LOG_DATE TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    MESSAGE VARCHAR(1000),
    CONSTRAINT FK_LOGS_TYPE_LOG FOREIGN KEY (IDTPL) REFERENCES TYPE_LOG(IDTPL),
    CONSTRAINT PK_LOGS PRIMARY KEY (GUILD_ID, IDTPL, LOG_DATE)
) PARTITION BY HASH(GUILD_ID);

-- Création des partitions pour la table LOGS
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE logs_partition_%s PARTITION OF LOGS FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Menu
CREATE TABLE MENU
(
    MID  INT PRIMARY KEY,
    DATE DATE,
    RID  INT,
    MENU_HASH VARCHAR(64),
    INGESTION_AT TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    LAST_CHECKED TIMESTAMP,
    CONSTRAINT FK_MENU_RESTAURANT FOREIGN KEY (RID) REFERENCES RESTAURANT (RID)
) PARTITION BY HASH(MID);

-- Création des partitions pour la table MENU
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE menu_partition_%s PARTITION OF MENU FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Repas
CREATE TABLE REPAS(
    RPID SERIAL PRIMARY KEY,
    TPR VARCHAR(10),
    MID INT,
    CONSTRAINT FK_REPAS_MENU FOREIGN KEY (MID) REFERENCES MENU(MID),
    CONSTRAINT CK_REPAS_TPR CHECK (TPR IN ('matin', 'midi', 'soir'))
) PARTITION BY HASH(RPID);

-- Création des partitions pour la table REPAS
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE repas_partition_%s PARTITION OF REPAS FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Catégorie
CREATE TABLE CATEGORIE(
    CATID SERIAL PRIMARY KEY,
    TPCAT VARCHAR(500),
    ORDRE INT,
    RPID INT,
    CONSTRAINT FK_CATEGORIE_REPAS FOREIGN KEY (RPID) REFERENCES REPAS(RPID)
) PARTITION BY HASH(CATID);

-- Création des partitions pour la table CATEGORIE
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE categorie_partition_%s PARTITION OF CATEGORIE FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Plat
CREATE TABLE PLAT(
    PLATID SERIAL PRIMARY KEY,
    LIBELLE VARCHAR(500)
) PARTITION BY HASH(PLATID);

-- Création des partitions pour la table PLAT
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE plat_partition_%s PARTITION OF PLAT FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Composition
CREATE TABLE COMPOSITION(
    CATID INT,
    ORDRE INT,
    PLATID INT,
    CONSTRAINT PK_COMPOSITION PRIMARY KEY (CATID, PLATID),
    CONSTRAINT FK_COMPOSITION_CATEGORIE FOREIGN KEY (CATID) REFERENCES CATEGORIE(CATID),
    CONSTRAINT FK_COMPOSITION_PLAT FOREIGN KEY (PLATID) REFERENCES PLAT(PLATID)
) PARTITION BY HASH(CATID, PLATID);

-- Création des partitions pour la table COMPOSITION
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE composition_partition_%s PARTITION OF COMPOSITION FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Plat canonique (CROUStillantClassifier) : un plat réel, toutes écritures confondues
-- ("Poulet à la basquaise", "POULET BASQUAISE (maison)" → même plat).
-- CLE       : clé déterministe calculée par croustillant_classifier
-- TYPE_PLAT : type par défaut ; le type d'une occurrence est donné par V_COMPOSITION_TYPEE
-- Un plat canonique existant n'est pas modifié par l'ingestion : un type revu à la main fait foi
-- (sauf un plat resté en AUTRE, jamais revu, qui prend le type d'une occurrence mieux renseignée).
CREATE TABLE PLAT_CANONIQUE(
    IDPC SERIAL PRIMARY KEY,
    CLE VARCHAR(500) NOT NULL,
    LIBELLE VARCHAR(500) NOT NULL,
    TYPE_PLAT VARCHAR(20) NOT NULL,
    VEGETARIEN BOOLEAN NOT NULL DEFAULT FALSE,
    CONFIANCE REAL NOT NULL,
    SOURCE VARCHAR(20) NOT NULL,
    A_REVOIR BOOLEAN NOT NULL DEFAULT FALSE,
    REVUE VARCHAR(200)[],
    CREE_LE TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    MIS_A_JOUR TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT UQ_PLAT_CANONIQUE_CLE UNIQUE (CLE),
    CONSTRAINT CK_PLAT_CANONIQUE_TYPE CHECK (TYPE_PLAT IN
        ('ENTREE', 'PLAT', 'ACCOMPAGNEMENT', 'DESSERT', 'FROMAGE', 'BOISSON', 'FORMULE', 'AUTRE')),
    CONSTRAINT CK_PLAT_CANONIQUE_CONFIANCE CHECK (CONFIANCE BETWEEN 0 AND 1)
);


-- Analyse d'un libellé brut (une ligne par PLAT)
-- NATURE    : DISH (plat), INFO (fermeture, horaire...), JUNK (séparateur...), ALLERGENS / PRICE (ligne orpheline)
-- TYPE_INFO : CLOSURE, NOTICE, APP, THEME, CATEGORY (si NATURE = INFO)
-- ALLERGENES: codes déclarés dans le libellé ("(1.3.7)"), référencent ALLERGENE.IDALLERGENE
CREATE TABLE PLAT_ANALYSE(
    PLATID INT PRIMARY KEY,
    NATURE VARCHAR(10) NOT NULL,
    TYPE_INFO VARCHAR(10),
    LIBELLE_NET VARCHAR(500),
    POINTS NUMERIC(4, 1),
    POINTS_NOTE VARCHAR(100),
    PRIX NUMERIC(6, 2)[],
    ALLERGENES SMALLINT[],
    ORIGINES VARCHAR(100)[],
    LABELS VARCHAR(100)[],
    VIANDES VARCHAR(50)[],
    DETAILS VARCHAR(500)[],
    VEGETARIEN BOOLEAN NOT NULL DEFAULT FALSE,
    STATION VARCHAR(100),
    INDICE_SECTION VARCHAR(20),
    DRAPEAUX VARCHAR(100)[],
    VERSION VARCHAR(20) NOT NULL,
    TRAITE_LE TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT FK_PLAT_ANALYSE_PLAT FOREIGN KEY (PLATID) REFERENCES PLAT(PLATID),
    CONSTRAINT CK_PLAT_ANALYSE_NATURE CHECK (NATURE IN ('DISH', 'INFO', 'JUNK', 'ALLERGENS', 'PRICE'))
);


-- Composants d'un libellé brut : 1..n plats canoniques ("Poisson pané, riz, ratatouille")
-- ORDRE : 0 = composant principal
CREATE TABLE PLAT_COMPOSANT(
    PLATID INT NOT NULL,
    ORDRE SMALLINT NOT NULL,
    IDPC INT NOT NULL,
    LIBELLE VARCHAR(500) NOT NULL,
    CONSTRAINT PK_PLAT_COMPOSANT PRIMARY KEY (PLATID, ORDRE),
    CONSTRAINT FK_PLAT_COMPOSANT_PLAT FOREIGN KEY (PLATID) REFERENCES PLAT(PLATID),
    CONSTRAINT FK_PLAT_COMPOSANT_CANONIQUE FOREIGN KEY (IDPC) REFERENCES PLAT_CANONIQUE(IDPC)
);


-- Type porté par une catégorie de menu ("Entrées" → ENTREE) ; NULL si catégorie vague ("A la carte")
CREATE TABLE TYPE_CATEGORIE(
    TPCAT VARCHAR(500) PRIMARY KEY,
    TYPE_PLAT VARCHAR(20)
);


-- Référentiel des allergènes (14 allergènes majeurs UE - règlement EU 1169/2011)
CREATE TABLE ALLERGENE(
    IDALLERGENE SERIAL PRIMARY KEY,
    CODE VARCHAR(50) UNIQUE NOT NULL,
    LIBELLE VARCHAR(255) NOT NULL
);

INSERT INTO ALLERGENE (CODE, LIBELLE) VALUES
    ('GLUTEN',        'Céréales contenant du gluten'),
    ('CRUSTACES',     'Crustacés'),
    ('OEUFS',         'Œufs'),
    ('POISSONS',      'Poissons'),
    ('ARACHIDES',     'Arachides'),
    ('SOJA',          'Soja'),
    ('LAIT',          'Lait'),
    ('FRUITS_A_COQUE','Fruits à coque'),
    ('CELERI',        'Céleri'),
    ('MOUTARDE',      'Moutarde'),
    ('SESAME',        'Graines de sésame'),
    ('SULFITES',      'Dioxyde de soufre et sulfites'),
    ('LUPIN',         'Lupin'),
    ('MOLLUSQUES',    'Mollusques');


-- Allergènes d'un plat
CREATE TABLE PLAT_ALLERGENE(
    PLATID INT,
    IDALLERGENE INT,
    CERTITUDE VARCHAR(20) NOT NULL,
    CONSTRAINT PK_PLAT_ALLERGENE PRIMARY KEY (PLATID, IDALLERGENE),
    CONSTRAINT FK_PLAT_ALLERGENE_PLAT FOREIGN KEY (PLATID) REFERENCES PLAT(PLATID),
    CONSTRAINT FK_PLAT_ALLERGENE_ALLERGENE FOREIGN KEY (IDALLERGENE) REFERENCES ALLERGENE(IDALLERGENE),
    CONSTRAINT CK_PLAT_ALLERGENE_CERTITUDE CHECK (CERTITUDE IN ('CONTIENT', 'PEUT_CONTENIR'))
) PARTITION BY HASH(PLATID, IDALLERGENE);

-- Création des partitions pour la table PLAT_ALLERGENE
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE plat_allergene_partition_%s PARTITION OF PLAT_ALLERGENE FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Valeurs nutritionnelles d'un plat (nullable car données pas toujours disponibles)
CREATE TABLE VALEURS_NUTRITIONNELLES(
    PLATID INT,
    ENERGIE_KJ FLOAT,
    ENERGIE_KCAL FLOAT,
    MATIERES_GRASSES FLOAT,
    ACIDES_GRAS_SATURES FLOAT,
    GLUCIDES FLOAT,
    SUCRES FLOAT,
    FIBRES FLOAT,
    PROTEINES FLOAT,
    SEL FLOAT,
    SOURCE VARCHAR(255),
    MISE_A_JOUR TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_VALEURS_NUTRITIONNELLES PRIMARY KEY (PLATID),
    CONSTRAINT FK_VALEURS_NUTRITIONNELLES_PLAT FOREIGN KEY (PLATID) REFERENCES PLAT(PLATID),
    CONSTRAINT CK_VALEURS_NUTRITIONNELLES_KJ CHECK (ENERGIE_KJ IS NULL OR ENERGIE_KJ >= 0),
    CONSTRAINT CK_VALEURS_NUTRITIONNELLES_KCAL CHECK (ENERGIE_KCAL IS NULL OR ENERGIE_KCAL >= 0)
) PARTITION BY HASH(PLATID);

-- Création des partitions pour la table VALEURS_NUTRITIONNELLES
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE valeurs_nutritionnelles_partition_%s PARTITION OF VALEURS_NUTRITIONNELLES FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Tâche
CREATE TABLE TACHE(
    ID SERIAL PRIMARY KEY,
    DEBUT TIMESTAMP,
    DEBUT_REGIONS INT,
    DEBUT_RESTAURANTS INT,
    DEBUT_TYPES_RESTAURANTS INT,
    DEBUT_MENUS INT,
    DEBUT_REPAS INT,
    DEBUT_CATEGORIES INT,
    DEBUT_PLATS INT,
    DEBUT_COMPOSITIONS INT,
    DEBUT_ACTIFS INT,
    FIN TIMESTAMP,
    FIN_REGIONS INT,
    FIN_RESTAURANTS INT,
    FIN_TYPES_RESTAURANTS INT,
    FIN_MENUS INT,
    FIN_REPAS INT,
    FIN_CATEGORIES INT,
    FIN_PLATS INT,
    FIN_COMPOSITIONS INT,
    FIN_ACTIFS INT,
    REQUETES INT,
    CONSTRAINT CK_STATISTIQUES CHECK (
        DEBUT_REGIONS <= FIN_REGIONS AND 
        DEBUT_RESTAURANTS <= FIN_RESTAURANTS AND 
        DEBUT_TYPES_RESTAURANTS <= FIN_TYPES_RESTAURANTS AND
        DEBUT_MENUS <= FIN_MENUS AND
        DEBUT_PLATS <= FIN_PLATS AND
        DEBUT <= FIN
    ),
    CONSTRAINT CK_STATISTIQUES_REQUETES CHECK (REQUETES >= 0)
) PARTITION BY HASH(ID);

-- Création des partitions pour la table TACHE
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE tache_partition_%s PARTITION OF TACHE FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Tâche log
CREATE TABLE TACHE_LOG(
    RID INT,
    IDTACHE INT,
    CONSTRAINT PK_TACHE_LOG PRIMARY KEY (RID, IDTACHE),
    CONSTRAINT FK_TACHE_LOG_RESTAURANT FOREIGN KEY (RID) REFERENCES RESTAURANT(RID),
    CONSTRAINT FK_TACHE_LOG_TACHE FOREIGN KEY (IDTACHE) REFERENCES TACHE(ID)
) PARTITION BY HASH(RID, IDTACHE);

-- Création des partitions pour la table TACHE_LOG
DO
$$
BEGIN
    FOR i IN 0..29 LOOP
        EXECUTE format('CREATE TABLE tache_log_partition_%s PARTITION OF TACHE_LOG FOR VALUES WITH (modulus 30, remainder %s)', i, i);
    END LOOP;
END;
$$;


-- Bucket
CREATE TABLE BUCKET(
    KEY VARCHAR(50) PRIMARY KEY,
    B_LIMIT INT,
    B_SECS INT,
    AJOUT TIMESTAMP,
    CONSTRAINT CK_BUCKET_SECS CHECK (B_SECS > 0)
);


-- Règles de refus des requêtes (non-respect des conditions d'utilisation de l'API)
-- Une requête correspondant à une règle active et non expirée est refusée (403).
--   CIBLE      : IP (CF-Connecting-IP ou IP du client), USER_AGENT, HEADER (HEADER_NOM), API_KEY (X-API-Key)
--   MODE       : EXACT, CONTIENT, REGEX (sans tenir compte de la casse), CIDR (plage d'IP, CIBLE = IP uniquement)
--   RAISON     : note interne, jamais renvoyée au client
--   EXPIRATION : NULL = définitif, sinon refus temporaire jusqu'à cette date
CREATE TABLE REGLE_REFUS(
    ID SERIAL PRIMARY KEY,
    CIBLE VARCHAR(20) NOT NULL,
    HEADER_NOM VARCHAR(100),
    MODE VARCHAR(10) NOT NULL DEFAULT 'EXACT',
    VALEUR TEXT NOT NULL,
    RAISON TEXT,
    ACTIF BOOLEAN NOT NULL DEFAULT TRUE,
    EXPIRATION TIMESTAMP,
    AJOUT TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT CK_REGLE_REFUS_CIBLE CHECK (CIBLE IN ('IP', 'USER_AGENT', 'HEADER', 'API_KEY')),
    CONSTRAINT CK_REGLE_REFUS_MODE CHECK (MODE IN ('EXACT', 'CONTIENT', 'REGEX', 'CIDR')),
    CONSTRAINT CK_REGLE_REFUS_HEADER CHECK ((CIBLE = 'HEADER') = (HEADER_NOM IS NOT NULL)),
    CONSTRAINT CK_REGLE_REFUS_CIDR CHECK (MODE <> 'CIDR' OR (CIBLE = 'IP' AND VALEUR::CIDR IS NOT NULL)),
    CONSTRAINT CK_REGLE_REFUS_VALEUR CHECK (VALEUR <> '')
);


-- Sauvegarde des requêtes (partitionnée par mois via CREATED_AT)
CREATE TABLE REQUESTS_LOGS(
    ID UUID NOT NULL,
    KEY VARCHAR(50),
    METHOD VARCHAR(500) NOT NULL,
    PATH TEXT NOT NULL,
    STATUS SMALLINT NOT NULL,
    PARAMS JSONB NOT NULL,
    REQUEST_HEADERS JSONB NOT NULL,
    RATELIMIT_LIMIT INT NOT NULL,
    RATELIMIT_REMAINING INT NOT NULL,
    RATELIMIT_USED INT NOT NULL,
    RATELIMIT_RESET INT NOT NULL,
    RATELIMIT_BUCKET BIGINT NOT NULL,
    PROCESS_TIME INT NOT NULL,
    API_VERSION VARCHAR(50) NOT NULL,
    hashed_ip VARCHAR(40),
    CREATED_AT TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (ID, CREATED_AT)
) PARTITION BY RANGE (CREATED_AT);

-- Création des partitions mensuelles (24 mois à partir d'avril 2025)
DO
$$
DECLARE
    start_date TIMESTAMP := '2025-04-01';
    partition_date TIMESTAMP;
    partition_name TEXT;
BEGIN
    FOR i IN 0..23 LOOP
        partition_date := start_date + (i * INTERVAL '1 month');
        partition_name := 'requests_logs_' || TO_CHAR(partition_date, 'YYYY_MM');
        EXECUTE format(
            'CREATE TABLE IF NOT EXISTS %I PARTITION OF REQUESTS_LOGS FOR VALUES FROM (TIMESTAMP %L) TO (TIMESTAMP %L)',
            partition_name,
            TO_CHAR(partition_date, 'YYYY-MM-DD HH24:MI:SS'),
            TO_CHAR(partition_date + INTERVAL '1 month', 'YYYY-MM-DD HH24:MI:SS')
        );
    END LOOP;
END;
$$;

-- Partition par défaut pour les données hors plage
CREATE TABLE requests_logs_default PARTITION OF REQUESTS_LOGS DEFAULT;


-- Données géographiques
CREATE TABLE GEO_DATA(
    COUNTRY_CODE VARCHAR(2),
    REGION VARCHAR(100),
    CITY VARCHAR(100) PRIMARY KEY,
    LATITUDE FLOAT,
    LONGITUDE FLOAT
);

-- Compteur cumulatif de sessions analytics par ville
CREATE TABLE GEO_USAGE(
    CITY VARCHAR(100) PRIMARY KEY,
    TOTAL BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT FK_GEO_USAGE_GEO_DATA FOREIGN KEY (CITY) REFERENCES GEO_DATA(CITY)
);

-- Indexes
CREATE INDEX idx_menu_date ON MENU (DATE);
CREATE INDEX idx_menu_rid_date ON MENU (RID, DATE);
CREATE INDEX idx_repas_tpr ON REPAS (TPR);
CREATE INDEX idx_repas_mid ON REPAS (MID);
CREATE INDEX idx_categorie_rpid ON CATEGORIE (RPID);
CREATE INDEX idx_categorie_tpcat ON CATEGORIE (TPCAT);
CREATE INDEX idx_plat_libelle ON PLAT (LIBELLE);
CREATE INDEX idx_tache_debut ON TACHE (DEBUT);
CREATE INDEX idx_tache_fin ON TACHE (FIN);
CREATE INDEX idx_bucket_key ON BUCKET (KEY);
CREATE INDEX idx_requests_logs_key ON REQUESTS_LOGS (KEY);
CREATE INDEX idx_requests_logs_created_at ON REQUESTS_LOGS (CREATED_AT);
CREATE INDEX idx_geo_data_region ON GEO_DATA (REGION);
CREATE INDEX idx_plat_canonique_a_revoir ON PLAT_CANONIQUE (A_REVOIR) WHERE A_REVOIR;
CREATE INDEX idx_plat_analyse_nature ON PLAT_ANALYSE (NATURE);
CREATE INDEX idx_plat_composant_idpc ON PLAT_COMPOSANT (IDPC);
CREATE INDEX idx_composition_platid ON COMPOSITION (PLATID);
CREATE INDEX idx_plat_allergene_allergene ON PLAT_ALLERGENE (IDALLERGENE);
CREATE INDEX idx_valeurs_nutritionnelles_kcal ON VALEURS_NUTRITIONNELLES (ENERGIE_KCAL);


-- Maintenance des partitions de REQUESTS_LOGS
-- Crée les partitions mensuelles manquantes pour les N prochains mois.
-- À appeler au démarrage de l'API ou via pg_cron.
CREATE OR REPLACE FUNCTION maintain_requests_logs_partitions(months_ahead INT DEFAULT 3)
RETURNS VOID AS $$
DECLARE
    partition_date TIMESTAMP;
    partition_name TEXT;
BEGIN
    FOR i IN 0..months_ahead LOOP
        partition_date := DATE_TRUNC('month', NOW()) + (i * INTERVAL '1 month');
        partition_name := 'requests_logs_' || TO_CHAR(partition_date, 'YYYY_MM');

        IF NOT EXISTS (
            SELECT 1 FROM pg_tables
            WHERE schemaname = 'public' AND tablename = partition_name
        ) THEN
            EXECUTE format(
                'CREATE TABLE %I PARTITION OF REQUESTS_LOGS FOR VALUES FROM (TIMESTAMP %L) TO (TIMESTAMP %L)',
                partition_name,
                TO_CHAR(partition_date, 'YYYY-MM-DD HH24:MI:SS'),
                TO_CHAR(partition_date + INTERVAL '1 month', 'YYYY-MM-DD HH24:MI:SS')
            );
            RAISE NOTICE 'Created partition %', partition_name;
        END IF;
    END LOOP;
END;
$$ LANGUAGE plpgsql;


-- Listener
CREATE OR REPLACE FUNCTION notifyOnInsert()
RETURNS TRIGGER AS $$
DECLARE
    payload TEXT;
BEGIN
    payload := row_to_json(NEW)::text;
    PERFORM pg_notify('insert', payload);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE TRIGGER notifyOnInsert
AFTER INSERT ON RESTAURANT
FOR EACH ROW
EXECUTE FUNCTION notifyOnInsert();


-- Listener for restaurant active state change
CREATE OR REPLACE FUNCTION notifyOnActifChange()
RETURNS TRIGGER AS $$
DECLARE
    payload TEXT;
BEGIN
    IF OLD.ACTIF IS DISTINCT FROM NEW.ACTIF THEN
        payload := row_to_json(NEW)::text;
        PERFORM pg_notify('actif_change', payload);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE TRIGGER notifyOnActifChange
AFTER UPDATE ON RESTAURANT
FOR EACH ROW
EXECUTE FUNCTION notifyOnActifChange();


-- Événements : historique des changements (menus, restaurants), diffusés en temps réel
-- par l'API (GET /v1/evenements). Créés par des triggers, notifiés sur le canal 'evenement'.
CREATE TABLE EVENEMENT(
    ID BIGSERIAL PRIMARY KEY,
    TYPE VARCHAR(50) NOT NULL,
    RID INT,
    DATE DATE,
    MID INT,
    DONNEES JSONB,
    CREATION TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_evenement_creation ON EVENEMENT (CREATION);
CREATE INDEX idx_evenement_rid ON EVENEMENT (RID);


-- Notification de chaque nouvel événement
CREATE OR REPLACE FUNCTION notifyOnEvenement()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM pg_notify('evenement', NEW.ID::text);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER notifyOnEvenement
AFTER INSERT ON EVENEMENT
FOR EACH ROW
EXECUTE FUNCTION notifyOnEvenement();


-- Événements des menus : création, ou modification réelle du contenu (MENU_HASH)
CREATE OR REPLACE FUNCTION evenementOnMenu()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO EVENEMENT (TYPE, RID, DATE, MID)
        VALUES ('menu.created', NEW.RID, NEW.DATE, NEW.MID);
    ELSIF OLD.MENU_HASH IS DISTINCT FROM NEW.MENU_HASH THEN
        INSERT INTO EVENEMENT (TYPE, RID, DATE, MID)
        VALUES ('menu.updated', NEW.RID, NEW.DATE, NEW.MID);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER evenementOnMenu
AFTER INSERT OR UPDATE OF MENU_HASH ON MENU
FOR EACH ROW
EXECUTE FUNCTION evenementOnMenu();


-- Événements des restaurants : création, activation / désactivation, ouverture / fermeture,
-- et modification des informations (hors colonnes techniques mises à jour à chaque passage)
CREATE OR REPLACE FUNCTION evenementOnRestaurant()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO EVENEMENT (TYPE, RID) VALUES ('restaurant.created', NEW.RID);
        RETURN NULL;
    END IF;

    IF OLD.ACTIF IS DISTINCT FROM NEW.ACTIF THEN
        INSERT INTO EVENEMENT (TYPE, RID, DONNEES)
        VALUES ('restaurant.actif', NEW.RID, jsonb_build_object('actif', NEW.ACTIF));
    END IF;

    IF OLD.OPENED IS DISTINCT FROM NEW.OPENED THEN
        INSERT INTO EVENEMENT (TYPE, RID, DONNEES)
        VALUES ('restaurant.opened', NEW.RID, jsonb_build_object('opened', NEW.OPENED));
    END IF;

    IF (
        OLD.IDREG, OLD.IDTPR, OLD.NOM, OLD.ADRESSE, OLD.LATITUDE, OLD.LONGITUDE, OLD.HORAIRES,
        OLD.JOURS_OUVERT, OLD.IMAGE_URL, OLD.EMAIL, OLD.TELEPHONE, OLD.ISPMR, OLD.ZONE,
        OLD.PAIEMENT, OLD.ACCES
    ) IS DISTINCT FROM (
        NEW.IDREG, NEW.IDTPR, NEW.NOM, NEW.ADRESSE, NEW.LATITUDE, NEW.LONGITUDE, NEW.HORAIRES,
        NEW.JOURS_OUVERT, NEW.IMAGE_URL, NEW.EMAIL, NEW.TELEPHONE, NEW.ISPMR, NEW.ZONE,
        NEW.PAIEMENT, NEW.ACCES
    ) THEN
        INSERT INTO EVENEMENT (TYPE, RID) VALUES ('restaurant.updated', NEW.RID);
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER evenementOnRestaurant
AFTER INSERT OR UPDATE ON RESTAURANT
FOR EACH ROW
EXECUTE FUNCTION evenementOnRestaurant();


-- Vue pour les statistiques
CREATE MATERIALIZED VIEW v_stats AS
SELECT
    1 AS id,
    (SELECT COUNT(*) FROM REGION) AS regions,
    (SELECT COUNT(*) FROM RESTAURANT) AS restaurants,
    (SELECT COUNT(*) FROM RESTAURANT WHERE ACTIF = TRUE) AS restaurants_actifs,
    (SELECT COUNT(*) FROM TYPE_RESTAURANT) AS types_restaurants,
    (SELECT COUNT(*) FROM MENU) AS menus,
    (SELECT COUNT(*) FROM REPAS) AS repas,
    (SELECT COUNT(*) FROM CATEGORIE) AS categories,
    (SELECT COUNT(*) FROM PLAT) AS plats,
    (SELECT COUNT(*) FROM COMPOSITION) AS compositions
WITH DATA;

CREATE UNIQUE INDEX IF NOT EXISTS v_stats_unique_idx ON v_stats (id);


-- Vue pour les insights des restaurants (couverture, variété, richesse, plats fréquents)
-- sur l'année scolaire en cours (du 1er septembre à hier).
--
-- Ces agrégats traversent PLAT -> COMPOSITION -> CATEGORIE -> REPAS -> MENU, quatre tables
-- partitionnées par HASH sur leur propre clé primaire (non alignée avec les clés de jointure) :
-- calculées en direct par restaurant sur une période aussi large, ces jointures dégénèrent en
-- boucles imbriquées qui parcourent les 30 partitions de chaque table pour chaque ligne de MENU
-- (plusieurs secondes par restaurant). Cette vue matérialisée fait le calcul une seule fois pour
-- tous les restaurants ; l'API n'a plus qu'à lire une ligne par RID.
--
-- Rafraîchie une fois par cycle d'ingestion (voir CROUStillant/__main__.py, juste après le
-- rafraîchissement de v_stats) : les chiffres sont donc à jour "à la dernière ingestion", ce qui
-- convient pour des statistiques qui ne changent qu'une fois par jour au plus.
CREATE MATERIALIZED VIEW v_restaurant_insights_summary AS
WITH bounds AS (
    SELECT
        (CASE
            WHEN EXTRACT(MONTH FROM CURRENT_DATE) >= 9
                THEN MAKE_DATE(EXTRACT(YEAR FROM CURRENT_DATE)::int, 9, 1)
            ELSE MAKE_DATE(EXTRACT(YEAR FROM CURRENT_DATE)::int - 1, 9, 1)
        END) AS periode_debut,
        (CURRENT_DATE - 1) AS periode_fin
),
base AS (
    SELECT
        M.RID,
        RP.RPID,
        C.CATID,
        CO.PLATID
    FROM MENU M
    CROSS JOIN bounds B
    JOIN REPAS RP ON RP.MID = M.MID
    JOIN CATEGORIE C ON C.RPID = RP.RPID
    LEFT JOIN COMPOSITION CO ON CO.CATID = C.CATID
    WHERE M.DATE BETWEEN B.periode_debut AND B.periode_fin
),
richness AS (
    SELECT
        RID,
        COUNT(DISTINCT RPID) AS nb_repas,
        COUNT(DISTINCT CATID) AS nb_categories,
        COUNT(PLATID) AS nb_plats,
        COUNT(DISTINCT PLATID) AS plats_uniques
    FROM base
    GROUP BY RID
),
ranked_dishes AS (
    SELECT
        RID,
        PLATID,
        COUNT(*) AS nb,
        ROW_NUMBER() OVER (PARTITION BY RID ORDER BY COUNT(*) DESC) AS rn
    FROM base
    WHERE PLATID IS NOT NULL
    GROUP BY RID, PLATID
),
top_dishes AS (
    SELECT
        RD.RID,
        JSONB_AGG(
            JSONB_BUILD_OBJECT('code', RD.PLATID, 'libelle', P.LIBELLE, 'total', RD.NB)
            ORDER BY RD.NB DESC
        ) AS plats_frequents
    FROM ranked_dishes RD
    JOIN PLAT P ON P.PLATID = RD.PLATID
    WHERE RD.RN <= 20
    GROUP BY RD.RID
)
SELECT
    R.RID AS rid,
    (SELECT periode_debut FROM bounds) AS periode_debut,
    (SELECT periode_fin FROM bounds) AS periode_fin,
    COALESCE(RI.nb_repas, 0) AS nb_repas,
    COALESCE(RI.nb_categories, 0) AS nb_categories,
    COALESCE(RI.nb_plats, 0) AS nb_plats,
    COALESCE(RI.plats_uniques, 0) AS plats_uniques,
    COALESCE(TD.plats_frequents, '[]'::jsonb) AS plats_frequents
FROM RESTAURANT R
LEFT JOIN richness RI ON RI.RID = R.RID
LEFT JOIN top_dishes TD ON TD.RID = R.RID
WHERE R.ACTIF = TRUE
WITH DATA;

CREATE UNIQUE INDEX IF NOT EXISTS v_restaurant_insights_summary_rid_idx ON v_restaurant_insights_summary (rid);


-- Vue pour le top 100 des plats les plus populaires (tous restaurants de type CROUS, IDTPR = 1).
-- Même jointure PLAT -> COMPOSITION -> CATEGORIE -> REPAS -> MENU -> RESTAURANT que `/plats/top`
-- calculait en direct à chaque requête ; précalculée ici et rafraîchie au même rythme que les
-- autres vues (voir CROUStillant/__main__.py).
CREATE MATERIALIZED VIEW v_plats_top AS
SELECT
    P.PLATID AS platid,
    P.LIBELLE AS libelle,
    COUNT(*) AS nb,
    ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS rang
FROM PLAT P
JOIN COMPOSITION CO ON P.PLATID = CO.PLATID
JOIN CATEGORIE C ON C.CATID = CO.CATID
JOIN REPAS RP ON RP.RPID = C.RPID
JOIN MENU M ON M.MID = RP.MID
JOIN RESTAURANT R ON R.RID = M.RID AND R.IDTPR = 1
GROUP BY P.PLATID, P.LIBELLE
ORDER BY nb DESC
LIMIT 100
WITH DATA;

CREATE UNIQUE INDEX IF NOT EXISTS v_plats_top_platid_idx ON v_plats_top (platid);


-- Type d'une occurrence (un plat servi dans une catégorie donnée) : le type par défaut du
-- plat canonique, sauf réinterprétation acceptée par la catégorie du jour (une pizza servie
-- en "Entrées" est une entrée ; une purée servie en "Plats" reste un accompagnement).
-- ⚠ Doit rester identique à OCCURRENCE_OVERRIDES (croustillant_classifier/analyzer.py).
CREATE VIEW V_COMPOSITION_TYPEE AS
SELECT
    CO.CATID,
    CO.ORDRE,
    CO.PLATID,
    PCO.ORDRE AS ORDRE_COMPOSANT,
    PC.IDPC,
    PC.LIBELLE,
    PC.TYPE_PLAT AS TYPE_DEFAUT,
    CASE
        WHEN PCO.ORDRE = 0 AND (PC.TYPE_PLAT, TC.TYPE_PLAT) IN (
            ('PLAT', 'ENTREE'), ('ENTREE', 'PLAT'),
            ('DESSERT', 'BOISSON'),
            ('DESSERT', 'FROMAGE'), ('FROMAGE', 'DESSERT')
        ) THEN TC.TYPE_PLAT
        ELSE PC.TYPE_PLAT
    END AS TYPE_PLAT
FROM COMPOSITION CO
JOIN CATEGORIE CA ON CA.CATID = CO.CATID
JOIN PLAT_COMPOSANT PCO ON PCO.PLATID = CO.PLATID
JOIN PLAT_CANONIQUE PC ON PC.IDPC = PCO.IDPC
LEFT JOIN TYPE_CATEGORIE TC ON TC.TPCAT = CA.TPCAT;
