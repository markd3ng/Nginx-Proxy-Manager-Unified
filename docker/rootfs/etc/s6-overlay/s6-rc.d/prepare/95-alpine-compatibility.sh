#!/command/with-contenv bash
# shellcheck shell=bash

set -e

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
    " 2>&1; then
        log_error "Node.js module compatibility check failed!"
        exit 1
    fi
    
    log_info "Node.js module compatibility check passed"
    
    # Ensure /data directory has proper permissions for SQLite
    if [ ! -d "/data" ]; then
        mkdir -p /data
    fi
    
    # Test SQLite write permissions in /data
    TEST_DB="/data/test_sqlite_write.db"
    if echo "CREATE TABLE test (id INTEGER); DROP TABLE test;" | sqlite3 "$TEST_DB" 2>/dev/null; then
        rm -f "$TEST_DB"
        log_info "SQLite write permissions check passed"
    else
        log_error "SQLite write permissions check failed in /data directory"
        exit 1
    fi
    
else
    log_info "Not running on Alpine Linux, skipping Alpine-specific checks"
fi

log_info 'Alpine Linux compatibility check completed'