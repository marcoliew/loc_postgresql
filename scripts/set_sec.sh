#!/bin/bash

# secrets-init.sh - Secure password initialization script for PostgreSQL and pgAdmin

set -e  # Exit immediately if any command fails

# Validate Docker container is running
if ! docker ps --filter "name=pg-primary" | grep -q pg-primary; then
    echo -e "\033[31mError: pg-primary container is not running\033[0m"
    exit 1
fi

# Create secrets directory with strict permissions
mkdir -p ./secrets
chmod 700 ./secrets
rm -f ./secrets/*.txt 2>/dev/null

# Function to validate password
validate_password() {
    local pass="$1"
    if [ -z "$pass" ]; then
        echo -e "\033[31mError: Password cannot be empty\033[0m"
        return 1
    fi
    if [ "${#pass}" -lt 8 ]; then
        echo -e "\033[33mWarning: Password should be at least 8 characters\033[0m"
    fi
    return 0
}

# Get PostgreSQL admin password
while true; do
    read -sp "Enter PostgreSQL admin password: " db_password; echo
    if validate_password "$db_password"; then
        break
    fi
done

# Get pgAdmin password
while true; do
    read -sp "Enter pgAdmin password: " pgadmin_password; echo
    if validate_password "$pgadmin_password"; then
        break
    fi
done

# Store passwords securely
echo "$db_password" > ./secrets/db_password.txt
echo "$pgadmin_password" > ./secrets/pgadmin_password.txt
chmod 600 ./secrets/*.txt

# Create .pgpass file
echo "pg-primary:5432:*:admin:${db_password}" > ~/.pgpass
chmod 600 ~/.pgpass

# Update PostgreSQL password with error handling
if docker exec -i pg-primary psql -U postgres -c "ALTER USER admin WITH PASSWORD '${db_password}';"; then
    echo -e "\n\033[32mPostgreSQL password updated successfully\033[0m"
else
    echo -e "\033[31mError: Failed to update PostgreSQL password\033[0m"
    exit 1
fi

# Verify pgAdmin password file was created
if [ ! -f "./secrets/pgadmin_password.txt" ]; then
    echo -e "\033[31mError: Failed to create pgAdmin password file\033[0m"
    exit 1
fi

# Success message with connection info
echo -e "\n\033[32mAll secrets configured successfully\033[0m"
echo -e "\nConnection details:"
echo "PostgreSQL Host: pg-primary"
echo "PostgreSQL Port: 5432"
echo "PostgreSQL User: admin"
echo "pgAdmin URL: http://localhost:5050"

exit 0