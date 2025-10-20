CREATE DATABASE rbacdata;

use rbacdata;

SHOW VARIABLES LIKE "secure_file_priv";

CREATE TABLE Users (
    id VARCHAR(50) PRIMARY KEY
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/users.csv'
INTO TABLE Users
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"' 
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

CREATE TABLE Roles (
    id INT PRIMARY KEY,
    parent_role_id INT,
    FOREIGN KEY (parent_role_id) REFERENCES Roles(id)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/roles.csv'
INTO TABLE Roles
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"' 
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

CREATE TABLE Permissions (
    id INT PRIMARY KEY
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/permissions.csv'
INTO TABLE Permissions
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"' 
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

CREATE TABLE RolePermissions (
    role_id INT,
    permission_id INT,
    PRIMARY KEY (role_id, permission_id),
    FOREIGN KEY (role_id) REFERENCES Roles(id),
    FOREIGN KEY (permission_id) REFERENCES Permissions(id)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/role_permissions.csv'
INTO TABLE RolePermissions
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"' 
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

CREATE TABLE UserRoles (
    user_id VARCHAR(50),
    role_id INT,
    PRIMARY KEY (user_id, role_id),
    FOREIGN KEY (user_id) REFERENCES Users(id),
    FOREIGN KEY (role_id) REFERENCES Roles(id)
);

SET FOREIGN_KEY_CHECKS = 0;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/user_roles.csv'
INTO TABLE UserRoles
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"' 
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE Constraints (
    role_id INT,
    mutually_exclusive BOOL,
    prerequisite_role_id INT,
    FOREIGN KEY (role_id) REFERENCES Roles(id),
    FOREIGN KEY (prerequisite_role_id) REFERENCES Roles(id)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/constraints.csv'
INTO TABLE Constraints
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"' 
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(role_id, mutually_exclusive, @prerequisite_role_id)
SET prerequisite_role_id = NULLIF(TRIM(@prerequisite_role_id), '') + 0;

---------------------------------------------------------------------------
-- 1 : Retrieve Users with Specific Permissions
SELECT DISTINCT ur.user_id
FROM UserRoles ur
JOIN RolePermissions rp ON ur.role_id = rp.role_id
JOIN Roles r ON ur.role_id = r.id
LEFT JOIN Roles parent ON r.parent_role_id = parent.id
LEFT JOIN RolePermissions prp ON parent.id = prp.role_id
WHERE rp.permission_id = '1' OR prp.permission_id = '1';

-- 2 : Recursive Query to Retrieve Role Hierarchy
SELECT @@GLOBAL.MAX_EXECUTION_TIME, @@SESSION.MAX_EXECUTION_TIME;

SET SESSION cte_max_recursion_depth = 1000000000;

WITH RECURSIVE RoleHierarchy AS (
    SELECT id, parent_role_id
    FROM Roles
    WHERE id = 'role_id'
    UNION ALL
    SELECT r.id, r.parent_role_id
    FROM Roles r
    JOIN RoleHierarchy rh ON rh.parent_role_id = r.id
)
SELECT id AS role_id FROM RoleHierarchy;

-- 3 : Retrieve All Ancestor Roles for a Specific Role

SET SESSION cte_max_recursion_depth = 1000000000;

	WITH RECURSIVE AncestorRoles AS (
		SELECT id, parent_role_id
		FROM Roles
		WHERE id = 3
		UNION ALL
		SELECT r.id, r.parent_role_id
		FROM Roles r
		JOIN AncestorRoles ar ON ar.parent_role_id = r.id
	)
	SELECT parent_role_id AS ancestor_role_id
	FROM AncestorRoles
	WHERE parent_role_id IS NOT NULL;

-- 4 : 

WITH RolePrerequisites AS (
    SELECT role_id, prerequisite_role_id
    FROM Constraints
    WHERE prerequisite_role_id IS NOT NULL
)
SELECT DISTINCT ur.user_id, rp.role_id AS role_without_prerequisite_id, rp.prerequisite_role_id AS missing_prerequisite_role_id
FROM UserRoles ur
JOIN RolePrerequisites rp ON ur.role_id = rp.role_id
WHERE NOT EXISTS (
    SELECT 1
    FROM UserRoles ur2
    WHERE ur2.user_id = ur.user_id
    AND ur2.role_id = rp.prerequisite_role_id
);

-- 5 : Retrieve all users who have a specific permission (e.g., permission ID 4533), considering role inheritance.

SELECT DISTINCT ur.user_id
FROM UserRoles ur
JOIN RolePermissions rp ON ur.role_id = rp.role_id
JOIN Roles r ON ur.role_id = r.id
LEFT JOIN Roles parent ON r.parent_role_id = parent.id
LEFT JOIN RolePermissions prp ON parent.id = prp.role_id
WHERE rp.permission_id = 4533 OR prp.permission_id = 4533;

-- 6 : 



