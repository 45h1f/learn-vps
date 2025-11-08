#!/bin/bash

################################################################################
# Example Practice Script for Linux Beginners
# Description: Demonstrates common bash scripting concepts
# Usage: bash example-script.sh
################################################################################

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print colored messages
print_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}➜ $1${NC}"
}

################################################################################
# Example 1: Variables
################################################################################
demo_variables() {
    print_header "Example 1: Variables"

    # String variables
    NAME="Linux User"
    GREETING="Hello"

    # Number variables
    COUNT=10
    YEAR=2024

    # Command output as variable
    CURRENT_DIR=$(pwd)
    DATE=$(date +%Y-%m-%d)

    echo "String: $GREETING, $NAME!"
    echo "Number: Count = $COUNT"
    echo "Command output: Current directory = $CURRENT_DIR"
    echo "Today's date: $DATE"
    echo ""
}

################################################################################
# Example 2: Conditional Statements
################################################################################
demo_conditionals() {
    print_header "Example 2: Conditional Statements"

    # If-else statement
    AGE=25
    if [ $AGE -ge 18 ]; then
        print_success "Age $AGE: You are an adult"
    else
        print_info "Age $AGE: You are a minor"
    fi

    # String comparison
    USERNAME="admin"
    if [ "$USERNAME" = "admin" ]; then
        print_info "Welcome, administrator!"
    else
        print_info "Welcome, $USERNAME!"
    fi

    # File existence check
    if [ -f "/etc/passwd" ]; then
        print_success "File /etc/passwd exists"
    else
        print_error "File /etc/passwd not found"
    fi

    echo ""
}

################################################################################
# Example 3: Loops
################################################################################
demo_loops() {
    print_header "Example 3: Loops"

    # For loop with range
    print_info "Counting from 1 to 5:"
    for i in {1..5}; do
        echo "  Number: $i"
    done
    echo ""

    # For loop with array
    print_info "Iterating through fruits:"
    FRUITS=("Apple" "Banana" "Orange" "Grape")
    for fruit in "${FRUITS[@]}"; do
        echo "  - $fruit"
    done
    echo ""

    # While loop
    print_info "While loop countdown:"
    COUNTER=3
    while [ $COUNTER -gt 0 ]; do
        echo "  $COUNTER..."
        ((COUNTER--))
        sleep 1
    done
    echo "  Done!"
    echo ""
}

################################################################################
# Example 4: Functions
################################################################################
# Simple function
greet_user() {
    local user_name=$1
    echo "Hello, $user_name! Welcome to bash scripting."
}

# Function with return value
calculate_sum() {
    local num1=$1
    local num2=$2
    local sum=$((num1 + num2))
    echo $sum
}

demo_functions() {
    print_header "Example 4: Functions"

    # Call function with parameter
    greet_user "Alice"
    greet_user "Bob"
    echo ""

    # Function with return value
    RESULT=$(calculate_sum 15 27)
    print_info "Sum of 15 + 27 = $RESULT"
    echo ""
}

################################################################################
# Example 5: File Operations
################################################################################
demo_file_operations() {
    print_header "Example 5: File Operations"

    # Create temporary directory
    TEMP_DIR="/tmp/bash_demo_$$"
    mkdir -p "$TEMP_DIR"
    print_success "Created temporary directory: $TEMP_DIR"

    # Create files
    echo "This is line 1" > "$TEMP_DIR/test.txt"
    echo "This is line 2" >> "$TEMP_DIR/test.txt"
    echo "This is line 3" >> "$TEMP_DIR/test.txt"
    print_success "Created test file with 3 lines"

    # Read file
    print_info "File contents:"
    while IFS= read -r line; do
        echo "  $line"
    done < "$TEMP_DIR/test.txt"
    echo ""

    # Count lines
    LINE_COUNT=$(wc -l < "$TEMP_DIR/test.txt")
    print_info "File has $LINE_COUNT lines"

    # Cleanup
    rm -rf "$TEMP_DIR"
    print_success "Cleaned up temporary directory"
    echo ""
}

################################################################################
# Example 6: User Input
################################################################################
demo_user_input() {
    print_header "Example 6: User Input"

    # Simple input
    read -p "Enter your name: " USER_NAME
    print_success "Nice to meet you, $USER_NAME!"

    # Yes/No prompt
    read -p "Do you like Linux? (y/n): " RESPONSE
    if [[ "$RESPONSE" =~ ^[Yy]$ ]]; then
        print_success "Great! Linux is awesome!"
    else
        print_info "Give it time, you'll love it!"
    fi
    echo ""
}

################################################################################
# Example 7: Case Statement
################################################################################
demo_case_statement() {
    print_header "Example 7: Case Statement"

    echo "Select an option:"
    echo "1) Display date"
    echo "2) Display current directory"
    echo "3) Display username"
    echo "4) Skip"
    read -p "Enter choice (1-4): " CHOICE

    case $CHOICE in
        1)
            print_info "Current date: $(date)"
            ;;
        2)
            print_info "Current directory: $(pwd)"
            ;;
        3)
            print_info "Username: $(whoami)"
            ;;
        4)
            print_info "Skipped"
            ;;
        *)
            print_error "Invalid choice"
            ;;
    esac
    echo ""
}

################################################################################
# Example 8: Arrays
################################################################################
demo_arrays() {
    print_header "Example 8: Arrays"

    # Declare array
    COLORS=("Red" "Green" "Blue" "Yellow")

    # Access elements
    print_info "First color: ${COLORS[0]}"
    print_info "Second color: ${COLORS[1]}"
    echo ""

    # Array length
    print_info "Total colors: ${#COLORS[@]}"
    echo ""

    # Add element
    COLORS+=("Purple")
    print_success "Added Purple to array"

    # Loop through array
    print_info "All colors:"
    for color in "${COLORS[@]}"; do
        echo "  - $color"
    done
    echo ""
}

################################################################################
# Example 9: String Manipulation
################################################################################
demo_string_manipulation() {
    print_header "Example 9: String Manipulation"

    TEXT="Hello World from Bash"

    # Length
    print_info "Length: ${#TEXT}"

    # Substring
    print_info "Substring (0-5): ${TEXT:0:5}"

    # Replace
    MODIFIED="${TEXT/Bash/Linux}"
    print_info "Replace: $MODIFIED"

    # Uppercase/Lowercase
    print_info "Uppercase: ${TEXT^^}"
    print_info "Lowercase: ${TEXT,,}"
    echo ""
}

################################################################################
# Example 10: Error Handling
################################################################################
demo_error_handling() {
    print_header "Example 10: Error Handling"

    # Try to create a file
    TEST_FILE="/tmp/test_$$"
    if touch "$TEST_FILE" 2>/dev/null; then
        print_success "Successfully created $TEST_FILE"
        rm -f "$TEST_FILE"
    else
        print_error "Failed to create $TEST_FILE"
    fi

    # Check command success
    if ls /nonexistent_directory 2>/dev/null; then
        print_success "Directory exists"
    else
        print_info "Directory doesn't exist (expected)"
    fi
    echo ""
}

################################################################################
# Main Menu
################################################################################
show_main_menu() {
    clear
    print_header "Bash Scripting Examples Menu"
    echo ""
    echo "Choose an example to run:"
    echo ""
    echo "  1)  Variables"
    echo "  2)  Conditional Statements"
    echo "  3)  Loops"
    echo "  4)  Functions"
    echo "  5)  File Operations"
    echo "  6)  User Input"
    echo "  7)  Case Statement"
    echo "  8)  Arrays"
    echo "  9)  String Manipulation"
    echo "  10) Error Handling"
    echo ""
    echo "  11) Run All Examples"
    echo "  0)  Exit"
    echo ""
}

run_all_examples() {
    demo_variables
    sleep 2
    demo_conditionals
    sleep 2
    demo_loops
    sleep 2
    demo_functions
    sleep 2
    demo_file_operations
    sleep 2
    demo_arrays
    sleep 2
    demo_string_manipulation
    sleep 2
    demo_error_handling

    print_header "All Examples Completed!"
    echo ""
}

################################################################################
# Main Script Execution
################################################################################
main() {
    while true; do
        show_main_menu
        read -p "Enter your choice: " MAIN_CHOICE
        echo ""

        case $MAIN_CHOICE in
            1) demo_variables ;;
            2) demo_conditionals ;;
            3) demo_loops ;;
            4) demo_functions ;;
            5) demo_file_operations ;;
            6) demo_user_input ;;
            7) demo_case_statement ;;
            8) demo_arrays ;;
            9) demo_string_manipulation ;;
            10) demo_error_handling ;;
            11) run_all_examples ;;
            0)
                print_success "Thank you for practicing bash scripting!"
                echo "Keep learning and experimenting! 🚀"
                exit 0
                ;;
            *)
                print_error "Invalid choice. Please try again."
                sleep 2
                ;;
        esac

        if [ "$MAIN_CHOICE" != "0" ]; then
            echo ""
            read -p "Press Enter to return to menu..."
        fi
    done
}

# Start the script
main
