# JSON to XML Translator

CS-4031 Compiler Construction — Assignment 04  
**Language:** C++ | **Tools:** Flex (lexer), Bison (parser)

---

## Build Instructions

Requires: `flex`, `bison`, `g++` (C++17)

```bash
make        # builds ./json2xml
make clean  # removes generated files and binary
```

---

## Run Instructions

```bash
./json2xml [--pretty] [--ast] < input.json
```

| Flag       | Effect                                              |
|------------|-----------------------------------------------------|
| *(none)*   | Compact single-line XML on stdout                   |
| `--pretty` | Pretty-printed (indented) XML (bonus)               |
| `--ast`    | Prints AST structure to stderr before XML (bonus)   |

### Examples

```bash
# Compact output
./json2xml < tests/test1.json

# Pretty-printed XML
./json2xml --pretty < tests/test5.json

# AST + pretty-printed XML
./json2xml --ast --pretty < tests/test3.json
```

---

## AST Structure

The AST is built during parsing by the Bison parser. Each node is a `ASTNode` struct (defined in `ast.hpp`) with:

| Field      | Type                     | Description                              |
|------------|--------------------------|------------------------------------------|
| `type`     | `NodeType` enum          | OBJECT, ARRAY, STRING, NUMBER, BOOL, NULL_NODE |
| `key`      | `std::string`            | JSON key (for object members)            |
| `value`    | `std::string`            | Scalar text (STRING, NUMBER, BOOL)       |
| `children` | `vector<ASTNode*>`       | Child nodes (for OBJECT and ARRAY)       |

**Node types:**

- `OBJECT` — a JSON object; children are its key-value members (each child carries its key in `key`)
- `ARRAY`  — a JSON array; children are the array elements
- `STRING` — a JSON string scalar; text stored in `value`
- `NUMBER` — a JSON number scalar (including scientific notation); text in `value`
- `BOOL`   — `true` or `false`; text in `value`
- `NULL_NODE` — JSON `null`; no value or children

A synthetic `OBJECT` root node (key = `"root"`) is always created as the tree root. When the top-level JSON is itself an object, its members are promoted directly under root. This maps cleanly to `<root>…</root>` in XML.

---

## Conversion Rules

| JSON construct         | XML output                                      |
|------------------------|-------------------------------------------------|
| Top-level value        | Wrapped in `<root> … </root>`                   |
| Object `{k:v, …}`     | `<k>…</k>` for each key-value pair              |
| String / Number / Bool | `<tag>value</tag>`                              |
| `null`                 | `<tag/>`                                        |
| Array `[a, b, c]`     | `<tag><item>a</item><item>b</item>…</tag>`      |
| Special XML chars      | Escaped: `&` → `&amp;`, `<` → `&lt;`, etc.    |

---

## Bonus Features Implemented

| Bonus                      | Details                                                     |
|----------------------------|-------------------------------------------------------------|
| Pretty-printed XML (+2)    | `--pretty` flag adds newlines + 2-space indentation per level |
| AST printing (+2)          | `--ast` flag dumps the full AST tree to stderr              |
| Column-based error (+2)    | Errors include line **and column** numbers                  |
| Unicode escape (+2)        | `\uXXXX` sequences decoded to UTF-8                         |
| Scientific notation (+2)   | Numbers like `6.022e23`, `1.5E-10` recognised by the lexer  |

---

## Test Files

| File                   | Description                                     |
|------------------------|-------------------------------------------------|
| `tests/test1.json`     | Simple flat object (from assignment examples)   |
| `tests/test2.json`     | Array of strings inside an object               |
| `tests/test3.json`     | Nested object + boolean                         |
| `tests/test4.json`     | Null value                                      |
| `tests/test5.json`     | Complex: nested objects, arrays of objects, null inside array |
| `tests/test6.json`     | Bonus: Unicode escapes, scientific notation, XML special chars |

Each test has a matching `*_expected.xml` file.

---

## Assumptions & Limitations

- Input must be UTF-8 (or ASCII-compatible). Surrogate pairs (`\uD800`–`\uDFFF`) are not specially handled beyond basic BMP decoding.
- JSON keys are assumed to be valid XML tag names (per assignment specification).
- The program reads from **stdin** and writes to **stdout**. Errors go to **stderr**.
- Only one error is reported (parse stops at first error).
