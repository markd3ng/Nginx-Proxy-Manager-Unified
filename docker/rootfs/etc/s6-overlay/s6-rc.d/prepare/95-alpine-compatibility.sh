#!/command/with-contenv bash
# shellcheck shell=bash

set -e

. /usr/bin/common.sh

log_info 'Checking Alpine Linux compatibility ...'

# Check if we're running on Alpine
if [ -f /etc/alpine-release ]; then
    ALPINE_VERSION=$(cat /etc/alpine-release)
    log_info "Running on Alpine Linux $ALPINE_VERSION"
    
    # Ensure SQLite is properly available
    if ! command -v sqlite3 >/dev/null 2>&1; then
        log_error "SQLite3 command not found!"
        exit 1
    fi
    
    # Test SQLite functionality
    if ! echo "SELECT 1;" | sqlite3 :memory: >/dev/null 2>&1; then
        log_error "SQLite3 functionality test failed!"
        exit 1
    fi
    
    log_info "SQLite3 compatibility check passed"
    
    # Ensure Node.js native modules work
    cd /app || exit 1
    
    # Test critical Node.js modules
    if ! node -e "
        try {
            require('sqlite3');
            console.log('✓ sqlite3 module loaded');
        } catch (e) {
            console.error('✗ sqlite3 module failed:', e.message);
            process.exit(1);
        }
        
        try {
            require('bcryptjs');
            console.log('✓ bcryptjs module loaded');
        } catch (e) {
            console.error('✗ bcryptjs module failed:', e.message);
            process.exit(1);
        }
        
        try {
            require('jsonwebtoken');
            console.log('✓ jsonwebtoken module loaded');
        } catch (e) {
            console.error('✗ jsonwebtoken module failed:', e.message);
            process.exit(1);
        }
        
        try {
            require('knex');
            console.log('✓ knex module loaded');
        } catch (e) {
            console.error('✗ knex module failed:', e.message);
            process.exit(1);
        }
        
        try {
            require('express');
            console.log('✓ express module loaded');
        } catch (e) {
            console.error('✗ express module failed:', e.message);
            process.exit(1);
        }
    " 2>&1; then
        log_error "Node.js module compatibility check failed!"
        exit 1
    fi
    
    log_info "Node.js module compatibility check passed"
    
    # Ensure /data directory has proper permissions for SQLite
    if [ ! -d "/data" ]; then
        mkdir -p /data
    fi
    
    # Create logs directory
    mkdir -p /data/logs
    chown -R "$PUID:$PGID" /data
    chmod 755 /data
    
    # Test SQLite write permissions in /data
    TEST_DB="/data/test_sqlite_write.db"
    if echo "CREATE TABLE test (id INTEGER); DROP TABLE test;" | sqlite3 "$TEST_DB" 2>/dev/null; then
        rm -f "$TEST_DB"
        log_info "SQLite write permissions check passed"
    else
        log_error "SQLite write permissions check failed in /data directory"
        exit 1
    fi
    
    # Test Node.js SQLite3 integration
    log_info "Testing Node.js SQLite3 integration..."
    if ! node -e "
        const sqlite3 = require('sqlite3');
        const db = new sqlite3.Database('/data/test_integration.db', (err) => {
            if (err) {
                console.error('SQLite3 integration failed:', err.message);
                process.exit(1);
            }
            console.log('✓ SQLite3 integration test passed');
            db.close();
        });
    " 2>&1; then
        log_error "Node.js SQLite3 integration test failed!"
        exit 1
    fi
    rm -f /data/test_integration.db
    
    # Test Knex database connection
    log_info "Testing Knex database connection..."
    if ! node -e "
        const knex = require('knex');
        const db = knex({
            client: 'sqlite3',
            connection: {
                filename: '/data/test_knex.db'
            },
            useNullAsDefault: true
        });
        
        db.raw('SELECT 1')
            .then(() => {
                console.log('✓ Knex database connection test passed');
                return db.destroy();
            })
            .catch((err) => {
                console.error('✗ Knex database connection failed:', err.message);
                process.exit(1);
            });
    " 2>&1; then
        log_error "Knex database connection test failed!"
        exit 1
    fi
    rm -f /data/test_knex.db
    
    # Check for musl libc compatibility issues
    log_info "Checking musl libc compatibility..."
    if ldd $(which node) | grep -q "musl"; then
        log_info "✓ Node.js is compiled with musl libc"
    else
        log_info "⚠ Node.js may not be optimized for musl libc"
    fi
    
    # Test process spawning (important for child processes)
    log_info "Testing process spawning..."
    if ! node -e "
        const { spawn } = require('child_process');
        const child = spawn('echo', ['test']);
        child.on('close', (code) => {
            if (code === 0) {
                console.log('✓ Process spawning test passed');
            } else {
                console.error('✗ Process spawning test failed');
                process.exit(1);
            }
        });
    " 2>&1; then
        log_error "Process spawning test failed!"
        exit 1
    fi
    
else
    log_info "Not running on Alpine Linux, skipping Alpine-specific checks"
fi

log_info 'Alpine Linux compatibility check completed'