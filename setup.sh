#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Northwind Database Setup Script ===${NC}"

# Function to print colored output
print_status() {
    echo -e "${YELLOW}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    print_error "Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

print_status "Downloading Northwind SQL file..."
curl -o northwind.sql https://raw.githubusercontent.com/pthom/northwind_psql/master/northwind.sql

if [ $? -eq 0 ]; then
    print_success "Northwind SQL file downloaded successfully"
else
    print_error "Failed to download Northwind SQL file"
    exit 1
fi

print_status "Stopping any existing containers..."
docker-compose down

print_status "Building and starting PostgreSQL container..."
docker-compose up -d

print_status "Waiting for PostgreSQL to be ready..."
# Wait for the container to be healthy
while ! docker-compose ps | grep -q "healthy"; do
    echo "Waiting for PostgreSQL to be ready..."
    sleep 4
done

print_success "PostgreSQL container is ready!"

print_status "Waiting additional time for database initialization..."
sleep 10

print_status "Executing query to export customers data to CSV..."

# Execute the query and export to CSV
docker-compose exec -T postgres psql -U postgres -d northwind -c "\COPY (SELECT customer_id, company_name, contact_name, contact_title, address, city, region, postal_code, country, phone, fax FROM customers ORDER BY customer_id) TO STDOUT WITH CSV HEADER" > customers.csv

if [ $? -eq 0 ]; then
    print_success "Customer data exported to customers.csv successfully!"
    print_status "File location: $(pwd)/customers.csv"
    
    # Show first few lines of the CSV file
    echo ""
    print_status "First 5 lines of customers.csv:"
    head -5 customers.csv
else
    print_error "Failed to export customer data to CSV"
    exit 1
fi

print_status "Container status:"
docker-compose ps

echo ""
print_success "Setup completed successfully!"
print_status "You can connect to the database using:"
print_status "  Host: localhost"
print_status "  Port: 5432"
print_status "  Database: northwind"
print_status "  Username: postgres"
print_status "  Password: postgres"
print_status ""
print_status "To stop the container, run: docker-compose down"
print_status "To view logs, run: docker-compose logs" 