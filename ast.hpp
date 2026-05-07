#pragma once

#include <string>
#include <vector>
#include <cstdio>

enum class NodeType {
    OBJECT,
    ARRAY,
    STRING,
    NUMBER,
    BOOL,
    NULL_NODE
};

struct ASTNode {
    NodeType            type;
    std::string         key;        // JSON key (for object members)
    std::string         value;      // Scalar value (STRING, NUMBER, BOOL)
    std::vector<ASTNode*> children; // Children (OBJECT members, ARRAY elements)

    ASTNode(NodeType t, const std::string& k = "", const std::string& v = "")
        : type(t), key(k), value(v) {}

    ~ASTNode() {
        for (auto* c : children) delete c;
    }

    void addChild(ASTNode* child) { children.push_back(child); }
};

//  XML character escaping
inline std::string xml_escape(const std::string& s) {
    std::string out;
    out.reserve(s.size());
    for (char c : s) {
        switch (c) {
            case '&':  out += "&amp;";  break;
            case '<':  out += "&lt;";   break;
            case '>':  out += "&gt;";   break;
            case '"':  out += "&quot;"; break;
            case '\'': out += "&apos;"; break;
            default:   out += c;        break;
        }
    }
    return out;
}

//  AST pretty-printer (bonus)
inline void print_ast(const ASTNode* node, int depth = 0) {
    std::string indent(depth * 2, ' ');
    std::string type_str;
    switch (node->type) {
        case NodeType::OBJECT:    type_str = "OBJECT";    break;
        case NodeType::ARRAY:     type_str = "ARRAY";     break;
        case NodeType::STRING:    type_str = "STRING";    break;
        case NodeType::NUMBER:    type_str = "NUMBER";    break;
        case NodeType::BOOL:      type_str = "BOOL";      break;
        case NodeType::NULL_NODE: type_str = "NULL";      break;
    }
    fprintf(stderr, "%s[%s]", indent.c_str(), type_str.c_str());
    if (!node->key.empty())   fprintf(stderr, " key=\"%s\"",   node->key.c_str());
    if (!node->value.empty()) fprintf(stderr, " value=\"%s\"", node->value.c_str());
    fprintf(stderr, "\n");
    for (const auto* child : node->children)
        print_ast(child, depth + 1);
}

//  XML generator 
inline void generate_xml(const ASTNode* node, const std::string& tag,
                          FILE* out, int depth, bool pretty) {
    auto indent = [&](int d) {
        if (pretty) { fprintf(out, "\n"); for (int i = 0; i < d * 2; i++) fputc(' ', out); }
    };

    switch (node->type) {
        case NodeType::NULL_NODE:
            indent(depth);
            fprintf(out, "<%s/>", tag.c_str());
            break;

        case NodeType::STRING:
        case NodeType::NUMBER:
        case NodeType::BOOL:
            indent(depth);
            fprintf(out, "<%s>%s</%s>",
                    tag.c_str(),
                    xml_escape(node->value).c_str(),
                    tag.c_str());
            break;

        case NodeType::OBJECT:
            indent(depth);
            fprintf(out, "<%s>", tag.c_str());
            for (const auto* child : node->children)
                generate_xml(child, child->key, out, depth + 1, pretty);
            indent(depth);
            fprintf(out, "</%s>", tag.c_str());
            break;

        case NodeType::ARRAY:
            indent(depth);
            fprintf(out, "<%s>", tag.c_str());
            for (const auto* child : node->children)
                generate_xml(child, "item", out, depth + 1, pretty);
            indent(depth);
            fprintf(out, "</%s>", tag.c_str());
            break;
    }
}

// Top-level entry: wraps everything in <root>
inline void ast_to_xml(const ASTNode* root, FILE* out, bool pretty) {
    if (pretty) {
        fprintf(out, "<root>");
        for (const auto* child : root->children)
            generate_xml(child, child->key, out, 1, pretty);
        fprintf(out, "\n</root>\n");
    } else {
        fprintf(out, "<root>");
        for (const auto* child : root->children)
            generate_xml(child, child->key, out, 0, pretty);
        fprintf(out, " </root>\n");
    }
}
