#  Makefile for json2xml 
CXX      := g++
CXXFLAGS := -std=c++17 -Wall -Wextra -O2
LEX      := flex
YACC     := bison

TARGET   := json2xml

# Generated source files
LEX_SRC  := scanner.cpp
PAR_SRC  := parser.tab.cpp
PAR_HDR  := parser.tab.hpp

SRCS     := $(PAR_SRC) $(LEX_SRC) main.cpp
OBJS     := $(SRCS:.cpp=.o)

#  Default target 
.PHONY: all clean test

all: $(TARGET)

#  Bison: generate parser.tab.cpp + parser.tab.hpp 
$(PAR_SRC) $(PAR_HDR): parser.y
	$(YACC) -d -o $(PAR_SRC) parser.y

#  Flex: generate scanner.cpp 
$(LEX_SRC): scanner.l $(PAR_HDR)
	$(LEX) -o $(LEX_SRC) scanner.l

#  Compile 
%.o: %.cpp
	$(CXX) $(CXXFLAGS) -c $< -o $@

# Link
$(TARGET): $(OBJS)
	$(CXX) $(CXXFLAGS) $^ -o $@

#  Run all test cases 
test: $(TARGET)
	@echo "── Test 1: Simple Object ──"
	@./$(TARGET) < tests/test1.json
	@echo ""
	@echo "── Test 2: Array of Scalars ──"
	@./$(TARGET) < tests/test2.json
	@echo ""
	@echo "── Test 3: Nested Object ──"
	@./$(TARGET) < tests/test3.json
	@echo ""
	@echo "── Test 4: Null ──"
	@./$(TARGET) < tests/test4.json
	@echo ""
	@echo "── Test 5: Mixed / Complex ──"
	@./$(TARGET) < tests/test5.json
	@echo ""
	@echo "── Test 6: Unicode + Scientific Notation (Bonus) ──"
	@./$(TARGET) --pretty < tests/test6.json

#  Pretty-print test 
pretty: $(TARGET)
	@./$(TARGET) --pretty < tests/test5.json

#  AST print test 
ast: $(TARGET)
	@./$(TARGET) --ast --pretty < tests/test3.json 2>&1

#  Clean 
clean:
	rm -f $(TARGET) $(OBJS) $(LEX_SRC) $(PAR_SRC) $(PAR_HDR)
