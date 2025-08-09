# Northwind Database Setup Script for Windows PowerShell

Write-Host "=== Northwind Database Setup Script ===" -ForegroundColor Green

# Function to print colored output
function Write-Status {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Yellow
}

function Write-Success {
    param([string]$Message)
    Write-Host "[SUCCESS] $Message" -ForegroundColor Green
}

function Write-Error {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

# Check if Docker is installed
try {
    docker --version | Out-Null
    Write-Success "Docker is installed"
} catch {
    Write-Error "Docker is not installed. Please install Docker Desktop first."
    exit 1
}

# Check if Docker Compose is installed
try {
    docker-compose --version | Out-Null
    Write-Success "Docker Compose is installed"
} catch {
    Write-Error "Docker Compose is not installed. Please install Docker Compose first."
    exit 1
}

Write-Status "Downloading Northwind SQL file..."
try {
    Invoke-WebRequest -Uri "https://raw.githubusercontent.com/pthom/northwind_psql/master/northwind.sql" -OutFile "northwind.sql"
    Write-Success "Northwind SQL file downloaded successfully"
} catch {
    Write-Error "Failed to download Northwind SQL file"
    exit 1
}

Write-Status "Stopping any existing containers..."
docker-compose down

Write-Status "Building and starting PostgreSQL container..."
docker-compose up -d

Write-Status "Waiting for PostgreSQL to be ready..."
# Wait for the container to be healthy
do {
    Write-Host "Waiting for PostgreSQL to be ready..."
    Start-Sleep -Seconds 5
    $containerStatus = docker-compose ps --format json | ConvertFrom-Json
} while ($containerStatus.State -ne "healthy" -and $containerStatus.State -ne "running")

Write-Success "PostgreSQL container is ready!"

Write-Status "Waiting additional time for database initialization..."
Start-Sleep -Seconds 10

Write-Status "Executing query to export customers data to CSV..."

# Execute the query and export to CSV
try {
    docker-compose exec -T postgres psql -U postgres -d northwind -c "\COPY (SELECT customer_id, company_name, contact_name, contact_title, address, city, region, postal_code, country, phone, fax FROM customers ORDER BY customer_id) TO STDOUT WITH CSV HEADER" | Out-File -FilePath "customers.csv" -Encoding UTF8

    Write-Success "Customer data exported to customers.csv successfully!"
    Write-Status "File location: $(Get-Location)\customers.csv"
} catch {
    Write-Error "Failed to export customer data to CSV"
    exit 1
}
    
    # Show first few lines of the CSV file
    Write-Host ""
    Write-Status "First 5 lines of customers.csv:"
    Get-Content "customers.csv" | Select-Object -First 5
    # End of try-catch block

Write-Status "Container status:"
docker-compose ps

Write-Host ""
Write-Success "Setup completed successfully!"
Write-Status "You can connect to the database using:"
Write-Status "  Host: localhost"
Write-Status "  Port: 5432"
Write-Status "  Database: northwind"
Write-Status "  Username: postgres"
Write-Status "  Password: postgres"
Write-Host ""
Write-Status "To stop the container, run: docker-compose down"
Write-Status "To view logs, run: docker-compose logs"