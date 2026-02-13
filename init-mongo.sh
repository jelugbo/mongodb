#!/bin/bash

# --- Configuration ---
REPLICA_SET_NAME="rs0"
PRIMARY_HOST="mongo_main:27017"
ADMIN_USER="lucas"
ADMIN_PASS="L00krat1ve"
AUTH_DB="admin"

# --- 1. Wait for the Primary Container to be Ready (Ping) ---
echo "Waiting for MongoDB on $PRIMARY_HOST to be reachable..."
until mongosh --host "$PRIMARY_HOST" --eval 'quit(db.runCommand({ ping: 1 }).ok ? 0 : 2)' >/dev/null 2>&1; do
  printf '.'
  sleep 1
done

echo ""
echo "MongoDB is reachable. Initiating replica set $REPLICA_SET_NAME..."

# --- 2. Initiate the Replica Set ---
# Note: This is idempotent, but will only succeed if the set hasn't been initialized.
mongosh --host "$PRIMARY_HOST" -u "$ADMIN_USER" -p "$ADMIN_PASS" --authenticationDatabase "$AUTH_DB" <<EOF
var config = {
    "_id": "$REPLICA_SET_NAME",
    "members": [
        { "_id": 0, "host": "mongo_main:27017", "priority": 3 },
        { "_id": 1, "host": "mongo_sec:27017" },
        { "_id": 2, "host": "mongo_tri:27017" }
    ]
};
rs.initiate(config);
EOF

echo "Replica set initiation command sent."

# --- 3. Wait for the replica set to be fully initialized and a Primary to be elected ---
echo "Waiting for replica set to stabilize and elect a primary..."
# NOTE: Using a single while loop with the correct check is generally cleaner
while true; do
    # Check if rs.status() returns ok: 1 (meaning the set is initialized)
    STATUS=$(mongosh --host "$PRIMARY_HOST" -u "$ADMIN_USER" -p "$ADMIN_PASS" --authenticationDatabase "$AUTH_DB" --eval 'rs.status().ok' --quiet)
    
    # Check if a Primary is elected (state 1)
    PRIMARY_STATE=$(mongosh --host "$PRIMARY_HOST" -u "$ADMIN_USER" -p "$ADMIN_PASS" --authenticationDatabase "$AUTH_DB" --eval 'rs.status().members[0].state' --quiet)
    
    if [ "$STATUS" == "1" ] && [ "$PRIMARY_STATE" == "1" ]; then
        PRIMARY_HOST_NAME=$(mongosh --host "$PRIMARY_HOST" -u "$ADMIN_USER" -p "$ADMIN_PASS" --authenticationDatabase "$AUTH_DB" --quiet --eval 'JSON.stringify(rs.status().members.find(member => member.stateStr === "PRIMARY"))' | jq -r '.name')
        echo "Replica set initialized successfully. Primary is: $PRIMARY_HOST_NAME"
        break
    else
        echo "Replica set not yet stable (Status: $STATUS, Primary State: $PRIMARY_STATE). Retrying in 5 seconds..."
        sleep 5
    fi
done

# --- 4. Create Application Users ---
echo "Creating application users..."

# User 1: shukwudi for 'churchlify'
echo "-> Creating user 'shukwudi' for database 'churchlify'..."
mongosh --host "$PRIMARY_HOST" -u "$ADMIN_USER" -p "$ADMIN_PASS" --authenticationDatabase "$AUTH_DB" <<EOF
db.getSiblingDB("churchlify").createUser({ 
    user: "shukwudi", 
    pwd: "L0k0m0t1f", 
    roles: [
        { role: "readWrite", db: "churchlify" }, 
        { role: "dbAdmin", db: "churchlify" }
    ]
});
EOF
echo "User 'shukwudi' created."

# User 2: abass for 'medicare'
echo "-> Creating user 'abass' for database 'medicare'..."
mongosh --host "$PRIMARY_HOST" -u "$ADMIN_USER" -p "$ADMIN_PASS" --authenticationDatabase "$AUTH_DB" <<EOF
db.getSiblingDB("medicare").createUser({ 
    user: "abass", 
    pwd: "Rap0nzel", 
    roles: [
        { role: "readWrite", db: "medicare" }, 
        { role: "dbAdmin", db: "medicare" }
    ]
});
EOF
echo "User 'abass' created."

echo "Initialization script finished successfully."