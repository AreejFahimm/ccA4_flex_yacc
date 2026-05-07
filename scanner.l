%{
/*
 * scanner.l - Flex lexer for JSON to XML translator
 * Supports: strings (with escape sequences + \uXXXX), numbers (including scientific notation),
 *           booleans, null, and all JSON punctuation.
 */

#include "ast.hpp"
#include "parser.tab.hpp"
#include <cstring>
#include <cstdlib>
#include <string>
#include <sstream>
#include <iomanip>

// Track column number for error reporting
int yycolumn = 1;

#define YY_USER_ACTION \
    yylloc.first_line   = yylloc.last_line   = yylineno; \
    yylloc.first_column = yycolumn;                        \
    yylloc.last_column  = yycolumn + (int)yyleng - 1;     \
    yycolumn           += (int)yyleng;

// Buffer for building string values
static std::string str_buf;

// Decode a \uXXXX Unicode escape into UTF-8
static std::string unicode_to_utf8(unsigned int codepoint) {
    std::string result;
    if (codepoint <= 0x7F) {
        result += (char)codepoint;
    } else if (codepoint <= 0x7FF) {
        result += (char)(0xC0 | (codepoint >> 6));
        result += (char)(0x80 | (codepoint & 0x3F));
    } else {
        result += (char)(0xE0 | (codepoint >> 12));
        result += (char)(0x80 | ((codepoint >> 6) & 0x3F));
        result += (char)(0x80 | (codepoint & 0x3F));
    }
    return result;
}
%}

%option noyywrap
%option yylineno
%option stack

/* States */
%x STRING

/* Number components */
DIGIT       [0-9]
DIGITS      {DIGIT}+
INT         -?(0|[1-9]{DIGITS}?)
FRAC        \.{DIGITS}
EXP         [eE][+-]?{DIGITS}
NUMBER      {INT}{FRAC}?{EXP}?

/* Whitespace */
WS          [ \t\r]+

%%

"{" { return LBRACE;   }
"}" { return RBRACE;   }
"[" { return LBRACKET; }
"]" { return RBRACKET; }
":" { return COLON;    }
"," { return COMMA;    }

"true"      { yylval.str_val = strdup("true");  return TOK_TRUE;  }
"false"     { yylval.str_val = strdup("false"); return TOK_FALSE; }
"null"      { return TOK_NULL; }

{NUMBER}    { yylval.str_val = strdup(yytext); return TOK_NUMBER; }

\"          { str_buf.clear(); BEGIN(STRING); }

<STRING>{
    \"      {
                /* End of string */
                yylval.str_val = strdup(str_buf.c_str());
                BEGIN(INITIAL);
                return TOK_STRING;
            }

    \\\"    { str_buf += '"';  }
    \\\\    { str_buf += '\\'; }
    \\\/    { str_buf += '/';  }
    \\b     { str_buf += '\b'; }
    \\f     { str_buf += '\f'; }
    \\n     { str_buf += '\n'; }
    \\r     { str_buf += '\r'; }
    \\t     { str_buf += '\t'; }

    \\u[0-9A-Fa-f]{4} {
                /* Unicode escape \uXXXX */
                unsigned int cp;
                sscanf(yytext + 2, "%4x", &cp);
                str_buf += unicode_to_utf8(cp);
            }

    \\[^\"\\bfnrtu] {
                fprintf(stderr, "Error: invalid escape sequence '%s' at line %d, column %d\n",
                        yytext, yylineno, yycolumn);
                exit(1);
            }

    \\.     {
                fprintf(stderr, "Error: invalid escape sequence '%s' at line %d, column %d\n",
                        yytext, yylineno, yycolumn);
                exit(1);
            }

    \n      {
                fprintf(stderr, "Error: unterminated string at line %d, column %d\n",
                        yylineno, yycolumn);
                exit(1);
            }

    <<EOF>> {
                fprintf(stderr, "Error: unterminated string at end of file\n");
                exit(1);
            }

    [^\\\"\n]+ { str_buf += yytext; }
}

\n          { yycolumn = 1; /* reset column on newline */ }
{WS}        { /* skip whitespace */ }

.           {
                fprintf(stderr, "Error: unexpected character '%s' at line %d, column %d\n",
                        yytext, yylineno, yycolumn);
                exit(1);
            }

%%
