# BT5110 Group 26 Project - Cycling Race Database Analysis

This repository contains the complete database design and analysis project for BT5110 course at NUS. The project involves designing and implementing a normalized database schema for cycling race data, performing OLAP queries, creating analytical dashboards, and building a star schema for data warehousing.

## 📁 Project Structure

```
Group_26/
├── Group26_Task2_Normalized_schema.sql          # Normalized database schema definition
├── Group26_Task2_Normalized_schema_data.sql     # Data insertion and population scripts
├── Group26_Task3_OLAP_Queries.sql               # OLAP queries for analytics
├── Group26_Task3_Dashboard.twb                  # Tableau dashboard workbook
└── Group26_Task4_StarSchema&Queries.sql         # Star schema design and queries
```

## 📋 Project Tasks

### Task 2: Normalized Database Schema
- **Schema Design**: Implementation of a normalized relational database following 3NF principles
- **Tables**: 
  - `riders` - Rider information including demographics and team affiliation
  - `individual_results` - Stage-by-stage race results
  - `exits` - Records of riders who withdrew from the race
- **Data Population**: Scripts to load data from CSV files into the database

**Files**: 
- [Group26_Task2_Normalized_schema.sql](Group26_Task2_Normalized_schema.sql)
- [Group26_Task2_Normalized_schema_data.sql](Group26_Task2_Normalized_schema_data.sql)

### Task 3: OLAP Queries and Dashboard
- **OLAP Analysis**: Complex analytical queries including:
  - GC (General Classification) rankings
  - Daily progression tracking
  - Performance analytics
  - Views for active riders and stage results
- **Dashboard**: Interactive Tableau visualization for race insights

**Files**: 
- [Group26_Task3_OLAP_Queries.sql](Group26_Task3_OLAP_Queries.sql)
- [Group26_Task3_Dashboard.twb](Group26_Task3_Dashboard.twb)

### Task 4: Star Schema & Data Warehouse
- **Dimensional Modeling**: Star schema design with:
  - **Dimension Tables**:
    - `dim_rider` - Rider dimension
    - `dim_team` - Team dimension
    - `dim_stage` - Stage dimension
  - **Fact Table**:
    - `fact_results` - Race results metrics
- **Data Warehouse Queries**: Optimized queries for business intelligence

**File**: 
- [Group26_Task4_StarSchema&Queries.sql](Group26_Task4_StarSchema&Queries.sql)

## 🚀 Getting Started

### Prerequisites
- PostgreSQL (version 17 or later)
- Tableau Desktop (for opening the dashboard file)
- CSV data files for the cycling race data

### Installation & Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd Group_26
   ```

2. **Set up PostgreSQL database**
   ```sql
   CREATE DATABASE cycling_race;
   ```

3. **Run the schema scripts in order**
   ```bash
   # Task 2: Create normalized schema
   psql -d cycling_race -f Group26_Task2_Normalized_schema.sql
   psql -d cycling_race -f Group26_Task2_Normalized_schema_data.sql
   
   # Task 3: Create OLAP views
   psql -d cycling_race -f Group26_Task3_OLAP_Queries.sql
   
   # Task 4: Create star schema
   psql -d cycling_race -f Group26_Task4_StarSchema&Queries.sql
   ```

4. **Open the Tableau Dashboard**
   - Launch Tableau Desktop
   - Open `Group26_Task3_Dashboard.twb`
   - Connect to your PostgreSQL database if prompted

## 📊 Database Schema Overview

### Normalized Schema (Task 2)
The normalized schema follows 3NF principles with tables for riders, individual results, and exits. This design eliminates redundancy and ensures data integrity.

### Star Schema (Task 4)
The star schema is optimized for analytical queries with a central fact table surrounded by dimension tables, enabling efficient aggregation and reporting.

## 🔍 Key Features

- **Normalized Design**: Ensures data integrity and eliminates redundancy
- **OLAP Capabilities**: Complex analytical queries for race insights
- **Visual Analytics**: Interactive Tableau dashboard for data exploration
- **Data Warehouse**: Star schema optimized for business intelligence
- **Performance Tracking**: GC rankings, daily progression, and stage analysis


## 📝 Notes

- Update the CSV file paths in the COPY commands to match your local directory structure
- Ensure PostgreSQL has appropriate permissions to read from the CSV file locations
- The Tableau dashboard requires a live connection to the PostgreSQL database

## 📄 License

This project is submitted as part of the BT5110 course requirements at NUS.

---

**Course**: BT5110  
**Institution**: National University of Singapore (NUS)  
**Academic Year**: 2025/2026
