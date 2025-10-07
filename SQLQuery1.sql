-- =========================================
-- Project: AI Integration Database
-- Milestone: 2
-- Developer: Sanchi Madaan
-- Description: This project will involve designing and managing an AI Integration Database, which will be used to support
-- workflows of users, AI models, datasets, predictions, and feedback. The solution shall ensure data integrity, enhance query 
-- performance, and integrate advanced SQL features such as triggers, roles, automation, and scheduled maintenance to make the 
-- database robust and scalable
-- =========================================

-- =========================================
-- Step 1: Create the Database
-- =========================================
CREATE DATABASE AIIntegrationDB;
GO

-- Set the current database context
USE AIIntegrationDB;
GO

-- =========================================
-- Step 2: DROP Statements for a Clean Start
-- =========================================
-- Drop tables if they exist to avoid errors when recreating them
DROP TABLE IF EXISTS Feedback;
DROP TABLE IF EXISTS Predictions;
DROP TABLE IF EXISTS Model_Dataset;
DROP TABLE IF EXISTS Datasets;
DROP TABLE IF EXISTS Models;
DROP TABLE IF EXISTS Users;
GO

-- =========================================
-- Step 3: Create Tables
-- =========================================

-- Create Table: Users
CREATE TABLE Users (
    UserID INT NOT NULL IDENTITY(1,1) CONSTRAINT PK_Users PRIMARY KEY,  
    FirstName VARCHAR(100) NOT NULL,  
    LastName VARCHAR(100) NOT NULL,  
    Email VARCHAR(100) NOT NULL UNIQUE
);
GO

-- Create Table: Models
CREATE TABLE Models (
    ModelID INT NOT NULL IDENTITY(1,1) CONSTRAINT PK_Models PRIMARY KEY,  
    ModelName VARCHAR(150) NOT NULL,  
    ModelVersion VARCHAR(150) NOT NULL
);
GO

-- Create Table: Datasets
CREATE TABLE Datasets (
    DatasetID INT NOT NULL IDENTITY(1,1) CONSTRAINT PK_Datasets PRIMARY KEY,  
    DatasetName VARCHAR(100) NOT NULL,  
    Type VARCHAR(50) NOT NULL CONSTRAINT CHK_DatasetType CHECK (Type IN ('TRAINING', 'TESTING'))
);
GO

-- Create Table: Model_Dataset (Bridge Table)
CREATE TABLE Model_Dataset (
    ModelDatasetID INT NOT NULL IDENTITY(1,1) CONSTRAINT PK_Model_Dataset PRIMARY KEY,  
    ModelID INT NOT NULL,  
    DatasetID INT NOT NULL,  

    -- Foreign Key Constraints
    CONSTRAINT FK_Models_leverages_Datasets FOREIGN KEY (ModelID) REFERENCES Models(ModelID),
    CONSTRAINT FK_Datasets_is_leveraged_by_Models FOREIGN KEY (DatasetID) REFERENCES Datasets(DatasetID)
);
GO

-- Create Table: Predictions
CREATE TABLE Predictions (
    PredictionID INT NOT NULL IDENTITY(1,1) CONSTRAINT PK_Predictions PRIMARY KEY,  
    ModelID INT NOT NULL,  
    UserID INT NOT NULL,  
    Output VARCHAR(255) NOT NULL,  
    Timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,  

    -- Foreign Key Constraints
    CONSTRAINT FK_Models_powers_Predictions FOREIGN KEY (ModelID) REFERENCES Models(ModelID),
    CONSTRAINT FK_Users_generates_Predictions FOREIGN KEY (UserID) REFERENCES Users(UserID)
);
GO

-- Create Table: Feedback
CREATE TABLE Feedback (
    FeedbackID INT NOT NULL IDENTITY(1,1) CONSTRAINT PK_Feedback PRIMARY KEY,  
    PredictionID INT NOT NULL,  
    Comments VARCHAR(255) NULL,  
    Rating INT NOT NULL CONSTRAINT CHK_Rating CHECK (Rating BETWEEN 1 AND 5),  

    -- Foreign Key Constraint
    CONSTRAINT FK_Predictions_receives_Feedback FOREIGN KEY (PredictionID) REFERENCES Predictions(PredictionID)
);

-- ========================================= 
-- Dropping Indexes
-- =========================================

-- Drop Index 1: Composite Index on ModelID and UserID in Predictions Table
DROP INDEX IF EXISTS IDX_Predictions_ModelID_UserID ON Predictions;
GO

-- Drop Index 2: Composite Index on PredictionID and Rating in Feedback Table
DROP INDEX IF EXISTS IDX_Feedback_PredictionID_Rating ON Feedback;
GO

-- =========================================
-- Index 1: Composite Index on ModelID and UserID in Predictions Table
-- =========================================
-- Purpose:
-- This composite index improves query performance when searching for predictions
-- made by a specific model for a specific user.
-- Example Use Case: Reporting predictions made by a model for a user.
-- Example Query:
-- SELECT PredictionID, Output
-- FROM Predictions
-- WHERE ModelID = 1 AND UserID = 2;
-- Expected Result:
-- Returns all predictions made by ModelID = 1 for UserID = 2.

CREATE INDEX IDX_Predictions_ModelID_UserID
ON Predictions (ModelID, UserID);
GO

-- =========================================
-- Index 2: Composite Index on PredictionID and Rating in Feedback Table
-- =========================================
-- Purpose:
-- This composite index improves query performance for filtering and aggregating
-- feedback based on PredictionID and Rating.
-- Example Use Case: Analyzing feedback ratings for a specific prediction.
-- Example Query:
-- SELECT AVG(Rating) AS AverageRating
-- FROM Feedback
-- WHERE PredictionID = 1;
-- Expected Result:
-- Returns the average rating for PredictionID = 1.

CREATE INDEX IDX_Feedback_PredictionID_Rating
ON Feedback (PredictionID, Rating);
GO

-- Query: Retrieve predictions made by a specific model for a specific user
-- Purpose: Quickly find predictions filtered by ModelID and UserID.
SELECT PredictionID, Output
FROM Predictions
WHERE ModelID = 9 AND UserID = 159;
-- Expected Result:
-- Returns all predictions made by ModelID = 9 for UserID = 159.

-- Query: Calculate the average feedback rating for a specific prediction
-- Purpose: Quickly analyze feedback ratings for a given prediction.
SELECT AVG(Rating) AS AverageRating
FROM Feedback
WHERE PredictionID = 1;
-- Expected Result:
-- Returns the average rating for PredictionID = 1.

-- Query: Retrieve all feedback entries with a high rating (>=4) for a prediction
-- Purpose: Identify high-rated feedback for specific predictions.
SELECT FeedbackID, Comments, Rating
FROM Feedback
WHERE PredictionID = 1 AND Rating >= 4;
-- Expected Result:
-- Returns all feedback entries for PredictionID = 1 with a rating >= 4.

-- =========================================
-- Purpose: Trigger to Validate ModelID in Predictions Table
-- =========================================

DROP TRIGGER IF EXISTS trg_Validate_ModelID;
GO

-- Create the trigger
CREATE TRIGGER trg_Validate_ModelID
ON Predictions
AFTER INSERT, UPDATE
AS
BEGIN
    -- Check for invalid ModelID values
    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN Models m ON i.ModelID = m.ModelID
        WHERE m.ModelID IS NULL
    )
    BEGIN
        -- Rollback the transaction and print an error message
        ROLLBACK TRANSACTION;
        PRINT 'Error: Invalid ModelID. The ModelID in Predictions does not exist in the Models table.';
    END
END;
GO

-- Insert a valid model into the Models table
INSERT INTO Models (ModelName, ModelVersion)
VALUES ('New Predictor', 'v1.1');
-- Expected Result:
-- Success. The new model is added to the Models table.

-- Insert a valid prediction using the existing ModelID
INSERT INTO Predictions (ModelID, UserID, Output)
VALUES (1, 1, 'A+ Grade');
-- Expected Result:
-- Success. Prediction is added since ModelID 1 exists in Models.

-- Attempt to insert a prediction with a non-existent ModelID
INSERT INTO Predictions (ModelID, UserID, Output)
VALUES (999, 1, 'A+ Grade');
-- Expected Result:
-- Fails. Transaction is rolled back, and the following message is printed:
-- "Error: Invalid ModelID. The ModelID in Predictions does not exist in the Models table."

-- Attempt to update an existing prediction with an invalid ModelID
UPDATE Predictions
SET ModelID = 999
WHERE PredictionID = 1;
-- Expected Result:
-- Fails. Transaction is rolled back, and the following message is printed:
-- "Error: Invalid ModelID. The ModelID in Predictions does not exist in the Models table."

-- =========================================
-- Drop Views
-- =========================================
DROP VIEW IF EXISTS vw_ActiveModelsWithDatasets;
GO

DROP VIEW IF EXISTS vw_FeedbackSummary;
GO

-- =========================================
-- Purpose: View for Active Models and Associated Datasets
-- =========================================
GO
CREATE OR ALTER VIEW vw_ActiveModelsWithDatasets
AS
SELECT 
    m.ModelName,
    m.ModelVersion,
    d.DatasetName,
    d.Type
FROM Models m
JOIN Model_Dataset md ON m.ModelID = md.ModelID
JOIN Datasets d ON md.DatasetID = d.DatasetID;
GO

-- Expected Result for SELECT:
-- Returns ModelName, ModelVersion, DatasetName, and Type for active models linked to datasets.
SELECT * FROM vw_ActiveModelsWithDatasets;

-- =========================================
-- Purpose: View for Feedback Summary
-- =========================================
GO
CREATE OR ALTER VIEW vw_FeedbackSummary
AS
SELECT 
    p.PredictionID,
    AVG(f.Rating) AS AverageRating,
    COUNT(f.FeedbackID) AS TotalFeedbackCount
FROM Predictions p
JOIN Feedback f ON p.PredictionID = f.PredictionID
GROUP BY p.PredictionID;
GO

-- Expected Result for SELECT:
-- Returns PredictionID, AverageRating, and TotalFeedbackCount for predictions with feedback.
SELECT * FROM vw_FeedbackSummary;

-- =========================================
-- Function
-- =========================================
-- Drop the function if it already exists
DROP FUNCTION IF EXISTS fn_GetCommentCount;
GO

-- Create the function
CREATE OR ALTER FUNCTION fn_GetCommentCount
(
    @PredictionID INT  -- Input parameter: The ID of the prediction
)
RETURNS INT
AS
BEGIN
    -- Declare a variable to store the count of comments
    DECLARE @CommentCount INT;

    -- Count the number of non-empty feedback comments for the given prediction
    SELECT @CommentCount = COUNT(*)
    FROM Feedback
    WHERE PredictionID = @PredictionID AND Comments IS NOT NULL AND LEN(Comments) > 0;

    -- Return the count of comments
    RETURN @CommentCount;
END;
GO

-- Get the count of comments for PredictionID = 1
SELECT dbo.fn_GetCommentCount(1) AS CommentCount;


-- =========================================
-- Drop Stored Procedure
-- =========================================
DROP PROCEDURE IF EXISTS sp_AssignDatasetToModel;
GO

-- =========================================
-- Purpose: Assign a Dataset to a Model
-- =========================================
CREATE OR ALTER PROCEDURE sp_AssignDatasetToModel
(
    @ModelID INT,      -- The ID of the model to assign
    @DatasetID INT     -- The ID of the dataset to assign
)
AS
BEGIN
    -- Start a transaction to ensure consistency
    BEGIN TRANSACTION;

    BEGIN TRY
        -- Step 1: Check if the Dataset is already assigned to the Model
        IF NOT EXISTS (
            SELECT 1
            FROM Model_Dataset
            WHERE ModelID = @ModelID AND DatasetID = @DatasetID
        )
        BEGIN
            -- Step 2: Assign the Dataset to the Model
            INSERT INTO Model_Dataset (ModelID, DatasetID)
            VALUES (@ModelID, @DatasetID);

            -- Output success message
            PRINT 'Dataset successfully assigned to the Model.';
        END
        ELSE
        BEGIN
            -- Skip the operation if the relationship already exists
            PRINT 'Dataset is already assigned to the Model.';
        END

        -- Commit the transaction
        COMMIT TRANSACTION;
    END TRY

    BEGIN CATCH
        -- Rollback the transaction in case of an error
        ROLLBACK TRANSACTION;

        -- Output error details
        PRINT 'Error occurred: ' + ERROR_MESSAGE();
    END CATCH
END;
GO

-- Testing the Procedure
EXEC sp_AssignDatasetToModel 
    @ModelID = 1, 
    @DatasetID = 2;
-- Expected Result:
-- If not already linked, links DatasetID 2 to ModelID 1 and outputs success.
-- If already linked, skips operation and outputs: "Dataset is already assigned to the Model."

-- ============================================
-- Inner Join
-- ============================================
-- Purpose: Retrieve detailed information about 
-- users, predictions, models, and feedback.
-- ============================================

SELECT 
    u.FirstName + ' ' + u.LastName AS FullName, -- Concatenate user's first and last name
    u.Email AS UserEmail,
    p.Output AS PredictionOutput,
    p.Timestamp AS PredictionTime,
    m.ModelName AS ModelUsed,
    m.ModelVersion AS ModelVersion,
    f.Comments AS FeedbackComments,
    f.Rating AS FeedbackRating
FROM 
    Users u
INNER JOIN 
    Predictions p ON u.UserID = p.UserID  -- Join Users and Predictions
INNER JOIN 
    Models m ON p.ModelID = m.ModelID    -- Join Predictions and Models
INNER JOIN 
    Feedback f ON p.PredictionID = f.PredictionID  -- Join Predictions and Feedback
WHERE 
    f.Rating >= 4  -- Only retrieve feedback with high ratings
ORDER BY 
    p.Timestamp DESC;  -- Order by prediction time

-- ============================================
-- Outer Join
-- ============================================
-- Purpose: Retrieve AI model usage summary, 
-- including predictions and feedback statistics.
-- Uses OUTER JOIN to include models without 
-- predictions or feedback.
-- ============================================

SELECT 
    m.ModelName AS ModelUsed,                 -- Name of the AI model
    m.ModelVersion AS ModelVersion,           -- Version of the AI model
    COUNT(p.PredictionID) AS TotalPredictions, -- Count of predictions
    COUNT(f.FeedbackID) AS TotalFeedbackEntries, -- Count of feedback entries
    AVG(f.Rating) AS AverageFeedbackRating    -- Average feedback rating
FROM 
    Models m
LEFT OUTER JOIN 
    Predictions p ON m.ModelID = p.ModelID    -- Include models without predictions
LEFT OUTER JOIN 
    Feedback f ON p.PredictionID = f.PredictionID -- Include predictions without feedback
GROUP BY 
    m.ModelName, m.ModelVersion               -- Group by model details
ORDER BY 
    TotalPredictions DESC;                    -- Order by the number of predictions

-- ============================================
-- Non-correlated
-- ============================================
-- Purpose: Retrieve PredictionID and associated
-- feedback for predictions with Rating = 5.
-- ============================================

SELECT 
    FeedbackID, 
    PredictionID, 
    Comments, 
    Rating
FROM 
    Feedback
WHERE 
    PredictionID IN (
        SELECT DISTINCT PredictionID 
        FROM Feedback 
        WHERE Rating = 5
    );

-- ============================================
-- Correlated
-- ============================================
-- Purpose: Retrieve predictions where the rating
-- exceeds the average rating for that prediction.
-- ============================================

SELECT 
    FeedbackID, 
    PredictionID, 
    Comments, 
    Rating
FROM 
    Feedback f
WHERE 
    Rating > (
        SELECT AVG(Rating) 
        FROM Feedback f2
        WHERE f2.PredictionID = f.PredictionID
    );

-- ============================================
-- Aggregate the Data
-- ============================================
-- Purpose: Aggregate feedback data to calculate
-- total feedback, average rating, and highest rating
-- for each prediction.
-- ============================================

SELECT 
    PredictionID,                             -- Grouping by PredictionID
    COUNT(FeedbackID) AS TotalFeedback,       -- Total number of feedback entries
    AVG(Rating) AS AverageRating,             -- Average rating
    MAX(Rating) AS HighestRating              -- Highest rating received
FROM 
    Feedback
GROUP BY 
    PredictionID                              -- Aggregating by PredictionID
ORDER BY 
    TotalFeedback DESC;                       -- Sort by total feedback in descending order

-- ============================================
-- Task: Create and demonstrate more than 2 roles/users interacting with database objects
-- ============================================

-- ============================================
-- Initial Setup and Cleanup
-- ============================================

-- Drop any existing roles and users
DROP ROLE IF EXISTS data_scientist_role;
DROP ROLE IF EXISTS ai_model_trainer_role;
DROP ROLE IF EXISTS feedback_analyst_role;

DROP USER IF EXISTS DataScientistUser;
DROP USER IF EXISTS ModelTrainerUser;
DROP USER IF EXISTS FeedbackAnalystUser;

IF EXISTS (SELECT * FROM sys.server_principals WHERE name = 'DataScientistLogin')
BEGIN
    DROP LOGIN DataScientistLogin;
END;

IF EXISTS (SELECT * FROM sys.server_principals WHERE name = 'ModelTrainerLogin')
BEGIN
    DROP LOGIN ModelTrainerLogin;
END;

IF EXISTS (SELECT * FROM sys.server_principals WHERE name = 'FeedbackAnalystLogin')
BEGIN
    DROP LOGIN FeedbackAnalystLogin;
END;

-- ============================================
-- Create Logins and Users
-- ============================================

CREATE LOGIN DataScientistLogin
WITH PASSWORD = 'Password123!', CHECK_POLICY = OFF;
CREATE USER DataScientistUser FOR LOGIN DataScientistLogin WITH DEFAULT_SCHEMA = [dbo];

CREATE LOGIN ModelTrainerLogin
WITH PASSWORD = 'Password123!', CHECK_POLICY = OFF;
CREATE USER ModelTrainerUser FOR LOGIN ModelTrainerLogin WITH DEFAULT_SCHEMA = [dbo];

CREATE LOGIN FeedbackAnalystLogin
WITH PASSWORD = 'Password123!', CHECK_POLICY = OFF;
CREATE USER FeedbackAnalystUser FOR LOGIN FeedbackAnalystLogin WITH DEFAULT_SCHEMA = [dbo];

-- ============================================
-- Create Roles
-- ============================================

CREATE ROLE data_scientist_role;
CREATE ROLE ai_model_trainer_role;
CREATE ROLE feedback_analyst_role;

-- ============================================
-- Grant Permissions and Assign Roles
-- ============================================

-- Permissions for Data Scientist Role
GRANT SELECT, INSERT, UPDATE ON Datasets TO data_scientist_role;
GRANT SELECT, INSERT, UPDATE ON Predictions TO data_scientist_role;

ALTER ROLE data_scientist_role ADD MEMBER DataScientistUser;

-- Permissions for AI Model Trainer Role
GRANT SELECT, INSERT, UPDATE, DELETE ON Models TO ai_model_trainer_role;
GRANT SELECT, INSERT, UPDATE ON Datasets TO ai_model_trainer_role;

ALTER ROLE ai_model_trainer_role ADD MEMBER ModelTrainerUser;

-- Permissions for Feedback Analyst Role
GRANT SELECT ON Feedback TO feedback_analyst_role;
GRANT SELECT ON Predictions TO feedback_analyst_role;

ALTER ROLE feedback_analyst_role ADD MEMBER FeedbackAnalystUser;

-- ============================================
-- Testing Permissions for Each Role
-- ============================================

-- ==========================
-- Test for Data Scientist
-- ==========================

EXECUTE AS USER = 'DataScientistUser';
SELECT USER;

-- Testing on Datasets table
-- Success: expected, has SELECT, INSERT, UPDATE permission
SELECT * FROM Datasets;
INSERT INTO Datasets (DatasetName, Type) VALUES ('New Dataset', 'TRAINING');
UPDATE Datasets SET Type = 'TESTING' WHERE DatasetName = 'New Dataset';

-- Failure: expected, no DELETE permission
DELETE FROM Datasets WHERE DatasetName = 'New Dataset';

REVERT;

-- ==========================
-- Test for AI Model Trainer
-- ==========================

EXECUTE AS USER = 'ModelTrainerUser';
SELECT USER;

-- Testing on Models table
-- Success: expected, full permission
SELECT * FROM Models;
INSERT INTO Models (ModelName, ModelVersion) VALUES ('New Model', 'v1.0');
UPDATE Models SET ModelVersion = 'v1.1' WHERE ModelName = 'New Model';
DELETE FROM Models WHERE ModelName = 'New Model';

-- Testing on Datasets table
-- Success: expected, has SELECT, INSERT, UPDATE permission
SELECT * FROM Datasets;
INSERT INTO Datasets (DatasetName, Type) VALUES ('Trainer Dataset', 'TRAINING');

-- Failure: expected, no DELETE permission
DELETE FROM Datasets WHERE DatasetName = 'Trainer Dataset';

REVERT;

-- ==========================
-- Test for Feedback Analyst
-- ==========================

EXECUTE AS USER = 'FeedbackAnalystUser';
SELECT USER;

-- Testing on Feedback table
-- Success: expected, has SELECT permission
SELECT * FROM Feedback;

-- Failure: expected, no INSERT permission
INSERT INTO Feedback (PredictionID, Comments, Rating) VALUES (1, 'Test Feedback', 5);

-- Testing on Predictions table
-- Success: expected, has SELECT permission
SELECT * FROM Predictions;

-- Failure: expected, no INSERT permission
INSERT INTO Predictions (ModelID, UserID, Output) VALUES (1, 2, 'Test Output');

REVERT;

-- ============================================
-- End of Script
-- ============================================
