#!/bin/bash

# =============================================================================
# Android App Renaming Script (Linux/Mac)
# =============================================================================
# This script renames your Android app name and package name in one go
#
# Usage:
#   ./rename-app.sh "My New App" "com.company.newapp" "https://api.newapp.com/"
#
# Example:
#   ./rename-app.sh "TaskMaster Pro" "com.acme.taskmaster" "https://api.taskmaster.io/"
# =============================================================================

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${BLUE}ℹ ${NC}$1"
}

print_success() {
    echo -e "${GREEN}✓ ${NC}$1"
}

print_warning() {
    echo -e "${YELLOW}⚠ ${NC}$1"
}

print_error() {
    echo -e "${RED}✗ ${NC}$1"
}

# Function to validate package name
validate_package_name() {
    if [[ ! $1 =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]]; then
        print_error "Invalid package name format!"
        echo "Package name must:"
        echo "  - Start with lowercase letter"
        echo "  - Contain at least 2 segments (e.g., com.example)"
        echo "  - Use only lowercase letters, numbers, and underscores"
        echo "  - Each segment must start with a letter"
        exit 1
    fi
}

# Function to validate URL
validate_url() {
    if [[ ! $1 =~ ^https?:// ]]; then
        print_error "Invalid API URL! Must start with http:// or https://"
        exit 1
    fi
}

# =============================================================================
# MAIN SCRIPT
# =============================================================================

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║        Android App Renaming Script v1.0                    ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Check if running from project root
if [ ! -f "settings.gradle.kts" ]; then
    print_error "Please run this script from the project root directory!"
    exit 1
fi

# Get parameters
if [ $# -eq 0 ]; then
    # Interactive mode
    print_info "Interactive Mode - Please provide the following information:"
    echo ""
    
    read -p "Enter new app name (e.g., 'TaskMaster Pro'): " NEW_APP_NAME
    read -p "Enter new package name (e.g., 'com.acme.taskmaster'): " NEW_PACKAGE_NAME
    read -p "Enter API base URL (e.g., 'https://api.taskmaster.io/'): " NEW_API_URL
else
    # Command line mode
    NEW_APP_NAME="$1"
    NEW_PACKAGE_NAME="$2"
    NEW_API_URL="${3:-https://api.yourapp.com/}"
fi

# Validate inputs
if [ -z "$NEW_APP_NAME" ]; then
    print_error "App name cannot be empty!"
    exit 1
fi

validate_package_name "$NEW_PACKAGE_NAME"
validate_url "$NEW_API_URL"

# Detect current package name from build.gradle.kts
if [ -f "app/build.gradle.kts" ]; then
    OLD_PACKAGE_NAME=$(grep -oP 'namespace = "\K[^"]+' app/build.gradle.kts | head -1)
    if [ -z "$OLD_PACKAGE_NAME" ]; then
        OLD_PACKAGE_NAME=$(grep -oP 'applicationId = "\K[^"]+' app/build.gradle.kts | head -1)
    fi
fi

# Fallback if not found
if [ -z "$OLD_PACKAGE_NAME" ]; then
    OLD_PACKAGE_NAME="com.yourapp.app"
fi

OLD_PACKAGE_PATH="${OLD_PACKAGE_NAME//./\/}"
NEW_PACKAGE_PATH="${NEW_PACKAGE_NAME//./\/}"

echo ""
print_info "Configuration Summary:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  App Name:     $NEW_APP_NAME"
echo "  Package:      $NEW_PACKAGE_NAME"
echo "  API URL:      $NEW_API_URL"
echo "  Old Package:  $OLD_PACKAGE_NAME"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

read -p "Continue with these settings? (y/n): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_warning "Operation cancelled by user"
    exit 0
fi

echo ""
print_info "Starting app renaming process..."
echo ""

# =============================================================================
# STEP 1: Update strings.xml
# =============================================================================
print_info "[1/8] Updating app name in strings.xml..."

STRINGS_FILE="app/src/main/res/values/strings.xml"
if [ -f "$STRINGS_FILE" ]; then
    # Backup
    cp "$STRINGS_FILE" "${STRINGS_FILE}.backup"
    
    # Update app name
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        sed -i '' "s|<string name=\"app_name\">.*</string>|<string name=\"app_name\">$NEW_APP_NAME</string>|g" "$STRINGS_FILE"
    else
        # Linux
        sed -i "s|<string name=\"app_name\">.*</string>|<string name=\"app_name\">$NEW_APP_NAME</string>|g" "$STRINGS_FILE"
    fi
    
    print_success "App name updated in strings.xml"
else
    print_warning "strings.xml not found, creating..."
    mkdir -p "app/src/main/res/values"
    cat > "$STRINGS_FILE" << EOF
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">$NEW_APP_NAME</string>
</resources>
EOF
    print_success "Created strings.xml with app name"
fi

# =============================================================================
# STEP 2: Update build.gradle.kts
# =============================================================================
print_info "[2/8] Updating build.gradle.kts..."

BUILD_GRADLE="app/build.gradle.kts"
cp "$BUILD_GRADLE" "${BUILD_GRADLE}.backup"

if [[ "$OSTYPE" == "darwin"* ]]; then
    sed -i '' "s|namespace = \"$OLD_PACKAGE_NAME\"|namespace = \"$NEW_PACKAGE_NAME\"|g" "$BUILD_GRADLE"
    sed -i '' "s|applicationId = \"$OLD_PACKAGE_NAME\"|applicationId = \"$NEW_PACKAGE_NAME\"|g" "$BUILD_GRADLE"
else
    sed -i "s|namespace = \"$OLD_PACKAGE_NAME\"|namespace = \"$NEW_PACKAGE_NAME\"|g" "$BUILD_GRADLE"
    sed -i "s|applicationId = \"$OLD_PACKAGE_NAME\"|applicationId = \"$NEW_PACKAGE_NAME\"|g" "$BUILD_GRADLE"
fi

print_success "Package name updated in build.gradle.kts"

# =============================================================================
# STEP 3: Update AndroidManifest.xml
# =============================================================================
print_info "[3/8] Updating AndroidManifest.xml..."

MANIFEST_FILE="app/src/main/AndroidManifest.xml"
if [ -f "$MANIFEST_FILE" ]; then
    cp "$MANIFEST_FILE" "${MANIFEST_FILE}.backup"
    
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|package=\"$OLD_PACKAGE_NAME\"|package=\"$NEW_PACKAGE_NAME\"|g" "$MANIFEST_FILE"
    else
        sed -i "s|package=\"$OLD_PACKAGE_NAME\"|package=\"$NEW_PACKAGE_NAME\"|g" "$MANIFEST_FILE"
    fi
    
    print_success "Package updated in AndroidManifest.xml"
fi

# =============================================================================
# STEP 4: Update API Base URL
# =============================================================================
print_info "[4/8] Updating API base URL..."

NETWORK_MODULE="app/src/main/java/$OLD_PACKAGE_PATH/di/NetworkModule.kt"
if [ -f "$NETWORK_MODULE" ]; then
    cp "$NETWORK_MODULE" "${NETWORK_MODULE}.backup"
    
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|.baseUrl(\".*\")|.baseUrl(\"$NEW_API_URL\")|g" "$NETWORK_MODULE"
    else
        sed -i "s|.baseUrl(\".*\")|.baseUrl(\"$NEW_API_URL\")|g" "$NETWORK_MODULE"
    fi
    
    print_success "API URL updated to: $NEW_API_URL"
fi

# =============================================================================
# STEP 5: Update package declarations in all Kotlin files
# =============================================================================
print_info "[5/8] Updating package declarations in Kotlin files..."

# Find all Kotlin files in the source directory
find app/src/main/java -type f -name "*.kt" | while read file; do
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|package $OLD_PACKAGE_NAME|package $NEW_PACKAGE_NAME|g" "$file"
        sed -i '' "s|import $OLD_PACKAGE_NAME|import $NEW_PACKAGE_NAME|g" "$file"
    else
        sed -i "s|package $OLD_PACKAGE_NAME|package $NEW_PACKAGE_NAME|g" "$file"
        sed -i "s|import $OLD_PACKAGE_NAME|import $NEW_PACKAGE_NAME|g" "$file"
    fi
done

print_success "Package declarations updated in all Kotlin files"

# =============================================================================
# STEP 6: Move files to new package structure
# =============================================================================
print_info "[6/8] Moving files to new package structure..."

NEW_DIR="app/src/main/java/$NEW_PACKAGE_PATH"
OLD_DIR="app/src/main/java/$OLD_PACKAGE_PATH"

if [ "$NEW_DIR" != "$OLD_DIR" ]; then
    # Create new directory structure
    mkdir -p "$NEW_DIR"
    
    # Move all files
    if [ -d "$OLD_DIR" ]; then
        # Use rsync if available, otherwise cp
        if command -v rsync &> /dev/null; then
            rsync -a "$OLD_DIR/" "$NEW_DIR/"
        else
            cp -r "$OLD_DIR"/* "$NEW_DIR/" 2>/dev/null || true
        fi
        print_success "Files moved to new package structure"
        
        # Remove old directory and its parents if empty
        rm -rf "$OLD_DIR"
        
        # Clean up empty parent directories
        PARENT_DIR=$(dirname "$OLD_DIR")
        while [ "$PARENT_DIR" != "app/src/main/java" ] && [ -d "$PARENT_DIR" ]; do
            if [ -z "$(ls -A "$PARENT_DIR" 2>/dev/null)" ]; then
                rmdir "$PARENT_DIR" 2>/dev/null || break
                PARENT_DIR=$(dirname "$PARENT_DIR")
            else
                break
            fi
        done
        
        print_success "Old package structure cleaned up"
    fi
else
    print_info "Package structure unchanged"
fi

# Also update test directories
for TEST_DIR in "app/src/androidTest/java/$OLD_PACKAGE_PATH" "app/src/test/java/$OLD_PACKAGE_PATH"; do
    if [ -d "$TEST_DIR" ]; then
        NEW_TEST_DIR="${TEST_DIR/$OLD_PACKAGE_PATH/$NEW_PACKAGE_PATH}"
        mkdir -p "$NEW_TEST_DIR"
        if command -v rsync &> /dev/null; then
            rsync -a "$TEST_DIR/" "$NEW_TEST_DIR/"
        else
            cp -r "$TEST_DIR"/* "$NEW_TEST_DIR/" 2>/dev/null || true
        fi
        rm -rf "$TEST_DIR"
        
        # Clean up empty parent directories
        PARENT_DIR=$(dirname "$TEST_DIR")
        while [[ "$PARENT_DIR" == *"/java/"* ]] && [ -d "$PARENT_DIR" ]; do
            if [ -z "$(ls -A "$PARENT_DIR" 2>/dev/null)" ]; then
                rmdir "$PARENT_DIR" 2>/dev/null || break
                PARENT_DIR=$(dirname "$PARENT_DIR")
            else
                break
            fi
        done
    fi
done

# =============================================================================
# STEP 7: Update test files
# =============================================================================
print_info "[7/8] Updating test files..."

# Update androidTest
if [ -d "app/src/androidTest/java" ]; then
    find app/src/androidTest/java -type f -name "*.kt" | while read file; do
        if [[ "$OSTYPE" == "darwin"* ]]; then
            sed -i '' "s|package $OLD_PACKAGE_NAME|package $NEW_PACKAGE_NAME|g" "$file"
            sed -i '' "s|import $OLD_PACKAGE_NAME|import $NEW_PACKAGE_NAME|g" "$file"
        else
            sed -i "s|package $OLD_PACKAGE_NAME|package $NEW_PACKAGE_NAME|g" "$file"
            sed -i "s|import $OLD_PACKAGE_NAME|import $NEW_PACKAGE_NAME|g" "$file"
        fi
    done
fi

# Update test
if [ -d "app/src/test/java" ]; then
    find app/src/test/java -type f -name "*.kt" | while read file; do
        if [[ "$OSTYPE" == "darwin"* ]]; then
            sed -i '' "s|package $OLD_PACKAGE_NAME|package $NEW_PACKAGE_NAME|g" "$file"
            sed -i '' "s|import $OLD_PACKAGE_NAME|import $NEW_PACKAGE_NAME|g" "$file"
        else
            sed -i "s|package $OLD_PACKAGE_NAME|package $NEW_PACKAGE_NAME|g" "$file"
            sed -i "s|import $OLD_PACKAGE_NAME|import $NEW_PACKAGE_NAME|g" "$file"
        fi
    done
fi

print_success "Test files updated"

# =============================================================================
# STEP 8: Clean build
# =============================================================================
print_info "[8/8] Cleaning build cache..."

./gradlew clean > /dev/null 2>&1 || true

print_success "Build cache cleaned"

# =============================================================================
# COMPLETION
# =============================================================================
echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║                  ✓ RENAMING COMPLETE!                      ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

print_success "App successfully renamed!"
echo ""
print_info "Summary of changes:"
echo "  ✓ App name:        $NEW_APP_NAME"
echo "  ✓ Package name:    $NEW_PACKAGE_NAME"
echo "  ✓ API URL:         $NEW_API_URL"
echo "  ✓ File structure:  Updated"
echo "  ✓ Build files:     Updated"
echo ""

print_info "Backup files created with .backup extension"
echo ""

print_warning "Next steps:"
echo "  1. Review the changes: git diff"
echo "  2. Build the project: ./gradlew build"
echo "  3. Run the app to verify everything works"
echo "  4. Update your signing config if needed"
echo "  5. Commit the changes: git add . && git commit -m 'Rename app'"
echo ""

print_info "To restore from backup (if needed):"
echo "  find . -name '*.backup' -exec sh -c 'mv \"\$1\" \"\${1%.backup}\"' _ {} \\;"
echo ""

print_success "Happy coding! 🚀"
echo ""
