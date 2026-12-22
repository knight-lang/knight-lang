# Official Knight Specifications (v3.2.0)
## Table of Contents
* [Overview](#overview)
	- [Undefined Behaviour](#undefined-behaviour)
* [Syntax](#syntax)
	- [Required Encoding](#required-encoding)
	- [Whitespace](#whitespace)
	- [Comments](#comments)
	- [Integer Literals](#integer-literals)
	- [String Literals](#string-literals)
	- [Variables](#parsing-variables)
	- [Functions](#parsing-functions)
	- [Parenthesis Groupings](#parenthesis-groupings)
	- [Parsing Example](#parsing-example)
	- [EBNF](#ebnf)
* [Types](#types)
	- [Context Overview](#context-overview)
	- [Integer](#integer)
	- [String](#string)
	- [Boolean](#boolean)
	- [Null](#null)
	- [List](#list)
	- [Block](#block)
* [Variables](#variables)
	- [Variable Evaluation](#variable-evaluation)
* [Functions](#functions)
	- [Evaluation Contexts](#evaluation-contexts)
	- [Nullary (arity 0)](#nullary-fns)
	- [Unary (arity 1)](#unary-fns)
	- [Binary (arity 2)](#binary-fns)
	- [Ternary (arity 3)](#ternary-fns)
	- [Quaternary (arity 4)](#quaternary-fns)
* [Extensions](#extensions)
	- [Command Line Arguments](#ext-command-line-arguments)
	- [Handling Undefined Behaviour](#ext-handling-undefined-behaviour)
	- [Functions](#ext-functions)
	- [Syntactic Sugar](#ext-syntactic-sugar)
	- [Additional Types](#ext-additional-types)
	- [Changing Functionality](#ext-changing-functionality)
	- [Extensibility](#ext-extensibility)

# Overview
Knight is a simple programming language, intentionally designed to be straightforward to implement in nearly any language. To ensure consistency across implementations, the Knight specs describe the _bare minimum_ requirements. However, implementations are allowed (and encouraged) to go beyond these bare minimum requirements, supporting things that might be easy in their host language.

(For example, if your language fully supports UTF-8, then you might consider supporting that. Or, if your language has 64 bit integers, maybe support that too?) Put another way, _writing_ Knight code is meant to be hard, so that writing implementations is easy.

## Undefined Behaviour
Yes, Knight has undefined behaviour, which is almost universally considered a bad idea (tm)—it makes a programmer's life harder but compiler implementation easier. However, since Knight's primary focus _is_ to make writing compilers easy (being somewhat usable is only secondary), undefined behaviour is crucial in making Knight implementable in everything, whether it be sed, Python, Prolog or APL.

Throughout this document, there will be places where something is described as **undefined behaviour**. If undefined behaviour is ever encountered during the parsing or execution of a Knight program, then the entire program is invalid; implementations may do whatever they want (including ignoring the error, segfaulting, custom extension behaviour, etc.).

Some forms of undefined behaviour may be easier to check than others, depending on the implementation language. For example, most implementations should be able to detect a division-by-zero error (e.g. by an exception being thrown). However, it may be impossible to detect standard out being closed (such as in brainf\*ck). Implementations are encouraged, but not required, to handle easily-checked undefined behaviour.

> [!IMPORTANT]
> To reiterate, if undefined behaviour is encountered at any point during the parsing or execution of a Knight program, the entire program is ill-defined, and implementations may do whatever they want.

# Syntax
Knight is a Polish-Notation (PN) language: Instead of the traditional "infix notation" (e.g. `output(1 + 2 * 4)`), functions come _before_ their arguments (e.g. `OUTPUT + 1 * 2 4`).

Knight also does not have a distinction between statements and expressions. Every function in Knight returns a value, which is then usable in other functions. So, instead of the c-style syntax of
```c
if (x < 3) {
	output("hi");
} else {
	output("bye");
}
```
Knight allows you to utilize the return value of `IF`:
```knight
OUTPUT IF < x 3 "hi" "bye"
```

Each Knight program must be exactly a single expression—such as `OUTPUT 3`, `; (= a 4) (OUTPUT (+ "a=" a))`, etc. An "empty" program (one with no expression whatsoever) is **undefined behaviour**, and conversely, one with any additional tokens after this first expression (i.e. anything other than [whitespace](#whitespace) and [comments](#comments)) is **undefined behaviour**.

## Required Encoding
To make Knight implementable in most languages, only the following subset of ASCII characters is required to be supported. Implementations may support a superset of this (for example, all of ASCII or Unicode), but this is not required.
```text
	[tab] [newline] [carriage return] [space]
	  ! " # $ % & ' ( ) * + , - . /
	0 1 2 3 4 5 6 7 8 9 : ; < = > ?
	@ A B C D E F G H I J K L M N O
	P Q R S T U V W X Y Z [ \ ] ^ _
	` a b c d e f g h i j k l m n o
	p q r s t u v w x y z { | } ~
```
It is **undefined behaviour** for any character not in this list to appear anywhere within Knight source code (including within [comments](#comments)) and [string](#string)s (including those returned from [`PROMPT`](#fn-prompt)). Again, implementations are free to support more than this, but this is the bare minimum.

## Whitespace
Due to the nature of Knight's syntax, whitespace isn't always necessary. For example, `OUTPUT1` should be parsed as two tokens, `OUTPUT` and `1`. However, there are some times that whitespace is needed in order to distinguish different tokens (such as between two identifiers).

Implementations are required to recognize a minimum of the following characters as whitespace:

- Tab (`0x09`, i.e. `\t`)
- Newline (`0x0a`, i.e. `\n`)
- Carriage return (`0x0d`, i.e. `\r`)
- Space (`0x20`, i.e. a space—` `)

Implementations are free to recognize characters outside of Knight's minimal character set as whitespace, such as Vertical Tabs (`0x0b`, i.e. `\v`) or Form Feed (`0x0c` i.e. `\f`).

### <a name=other-blank-characters></a> Other "Blank" Characters: `(`, `)`, and `:`
While not defined as whitespace, implementations are free to ignore `(`, `)`, and `:` in source files. This is because for valid Knight programs, `(` and `)` do nothing (see [Parenthesis Groupings](#parenthesis-groupings)), whereas [`:`](#fn-noop) is a function that simply returns its argument, and so could always be omitted.

## Comments
Comments in Knight start with pound sign (`0x23`, i.e. `#`) and go until either a newline character (`0x0a`, i.e. `\n`) or end of file is encountered. Everything after the `#` should be ignored by the parser. There are no multiline or embedded comments in Knight.

As mentioned in the [the required encoding section](#required-encoding), it's **undefined behaviour** for comments to contain illegal characters. However, like all other undefined behaviour in Knight, implementations are free to define their own behaviour when it is encountered (and thus may allow non-Knight-encoding characters in comments).

For those familiar with regex, comments are `/#[^\n]*(\n|$)/`.

## Integer Literals
[Integer](#integer) literals are simply a sequence of ASCII digits (i.e. `0` (`0x30`) through `9` (`0x39`)). Leading `0`s do not indicate octal integers (e.g. `011` is the number eleven, not nine). No other bases are supported, and only integral numbers are allowed. Note that, unlike most other languages, integers are allowed to be followed by any non-digit character. As such, `+1a` should be parsed as `+` then `1` then `a`.

Like some languages, Knight doesn't have negative integer literals. Instead, the [`~`](#fn-negate) (numerical negation) function must be used: `~5`. However, implementations are free to parse this as the integer `-5`, as it has the same effect.

It is **undefined behaviour** for integer literals to be larger than the [maximum required size](#integer-bounds).

For those familiar with regex, integers are `/[0-9]+/`.

## String Literals
[String](#string) literals in Knight begin with either a single quote (`0x27`, i.e. `'`) or a double quote (`0x22`, i.e. `"`). All characters are taken literally until the opening quote is encountered again. This means that there are no escape sequences within string literals; if you want a newline character, you will have to do:
```knight
OUTPUT "this is a newline:
cool, right?"
```
Due to the lack of escape sequences, each string may only contain one of the two types of quotes (as the same quote again denotes the end of a string). There is no difference between single quoted or double quoted strings (aside from the fact that double quotes can appear in single-quoted strings and vice versa).

It is **undefined behaviour** for string literals to not have a closing quote. While highly unlikely to be encountered in an actual program, it is also **undefined behaviour** for a string literal's length to exceed the [maximum integer size](#integer-bounds).

For those familiar with regex, strings are `/'[^']*'|"[^"]*"/`.

## <a name=parsing-variables></a> Variables
In Knight, all [variable](#variables)s are lower case (upper case letters are reserved for builtin functions). Variable names must start with an ASCII lower case letter (i.e. `a` (`0x61`) through `z` (`0x7a`)) or an underscore (`_` (`0x5f`)). After the initial letter, variable names may optionally include lower case letters, underscores, or ASCII digits (i.e. `0` (`0x30`) through `9` (`0x39`)). Note that since upper case letters are not a part of variable names, they're allowed to immediately follow variables. `+aRANDOM` should be parsed as `+`, `a`, and `RANDOM`.

For those familiar with regex, variables are `/^[a-z_][a-z_0-9]{0,126}$/`.

Implementations are required to support variable names of at most 127 characters, although they may choose to allow longer variable names. It is **undefined behaviour** for programs to have variable names longer than 127 characters.

Implementations are only required to support a maximum of 65535 variables (however they may support more than that if they want). If a Knight program ever has more than 65535 variables, including variables only ever encountered during parsing (but are never executed, eg `IF FALSE variable`), it is **undefined behaviour**.

## <a name=parsing-functions></a> Functions
In Knight, there are two different styles of functions: symbolic and word-based. In both cases, the function is able to uniquely identified by its first character; the distinction merely determines how the name is parsed.

Symbolic functions are functions that are just single symbol, such as `;` or `%`. Unlike word-based functions, they should not consume additional characters following them. The character stream `+++` should be parsed identically to `+ + +`—three separate addition functions.

Word-based functions start with a single uppercase letter (ie `A` (`0x41`) through `Z` (`0x5a`)), and must exactly match a function name, or a prefix of it: For example, to represent the [`RANDOM`](#fn-random), a Knight program could write out `R`, `RA`, `RAN`, `RAND`, `RANDO`, or `RANDOM`. However, `RANDOMINT` would not be allowed (`RANDOMINT` is not a prefix), nor would `RANDINT` be (although both `RANDOM` and `RANDINT` share `RAND` as a prefix, `RANDINT` is not itself a prefix of `RANDOM`). It is **undefined behaviour** for a word function to not exactly map to a function name or a prefix thereof.

> [!NOTE]
> Knight was very intentionally designed so every word-based function is uniquely identifiable by the initial
> character---such as `O` for `OUTPUT`, `R` for `RANDOM`, etc.---and contain only uppercase letters. Implementations
> are free to parse the first character as the name of the function, and then ignore any remaining upper-case letters.

Every function has a predetermined arity: There are no variadic functions. After parsing a function's name, an amount of expressions corresponding to that function's arity should be parsed: For example, after parsing a `+`, two expressions must be parsed, such as `+ 1 2`. It is **undefined behaviour** for a program to contain fewer expressions than are required for the function. While not necessary, it's recommended to provide some form of error message (if easy to implement), such as `line 10: missing argument 2 for '+'`, or even `missing an argument for '+'`.

The list of required functions are as follows. Implementations may define additional symbolic or keyword-based functions if desired.

- Arity `0`: [`TRUE`](#fn-true), [`FALSE`](#fn-false), [`NULL`](#fn-null), [`@`](#fn-empty-list),
             [`PROMPT`](#fn-prompt), [`RANDOM`](#fn-random)
- Arity `1`: [`:`](#fn-noop), [`BLOCK`](#fn-block), [`CALL`](#fn-call), [`QUIT`](#fn-quit),
             [`DUMP`](#fn-dump), [`OUTPUT`](#fn-output), [`LENGTH`](#fn-length), [`!`](#fn-not),
             [`~`](#fn-negate), [`ASCII`](#fn-ascii), [`,`](#fn-box), [`[`](#fn-head), [`]`](#fn-tail)
- Arity `2`: [`+`](#fn-add), [`-`](#fn-subtract), [`*`](#fn-multiply), [`/`](#fn-divide),
             [`%`](#fn-remainder), [`^`](#fn-power), [`<`](#fn-less-than), [`>`](#fn-greater-than),
             [`?`](#fn-equals), [`&`](#fn-and), [`|`](#fn-or), [`;`](#fn-then), [`=`](#fn-assign),
             [`WHILE`](#fn-while)
- Arity `3`: [`IF`](#fn-if), [`GET`](#fn-get)
- Arity `4`: [`SET`](#fn-set)

### <a name=literal-functions></a> Literal Functions
Short note on the `TRUE`/`FALSE`/`NULL`/`@` functions: As they are functions that take no arguments and simply return a value (true, false, null, and an empty list, respectively), they can be instead interpreted as literals. That is, there's no functional difference between parsing `TRUE` as a function that returns `true` when executed and parsing `TRUE` simply as the true value.

### Implementation-Defined Functions
Implementations may define their own functions that go beyond what the Knight specs specify. Note that the `X` function name is explicitly reserved for extensions. See [Extensions](#extensions) for more details.

## Parenthesis Groupings
Because Knight is a polish-notation language with only fixed-arity functions (see [Functions](#functions)), grouping is not at all required to make valid programs. But writing large Knight programs can get a bit difficult, as a single mistake can lead to the parser misinterpreting everything. So, as an aid, the left and right round parenthesis (`0x28` and `0x29`, i.e. `(` and `)`) can be used to enclose expressions. It is **undefined behaviour** for these parentheses to not enclose a single expression.

Since these parentheses do not change the parsing of valid Knight programs, and don't affect the runtime in any way whatsoever, implementations _are free to ignore them when parsing_. These implementations will still run valid Knight programs correctly.

This requirement for valid Knight programs simply exists so that implementations that wish to do parenthesis checking won't accidentally reject valid programs. Here are some examples of programs:
```knight
OUTPUT * a 2         # legal, no parens
(OUTPUT * a 2)       # legal, parens are valid
(OUTPUT (* (a) (2))) # legal, parens are valid
OUTPUT * ((((a)))) 2 # legal, parens can nest.
= (a) 4              # legal, identifiers here are no different

OUTPUT (* a 2  # illegal, mismatched parens
OUTPUT (*) a 2 # illegal, not enclosing a single expression
OUTPUT ((*) a 2) # illegal, the `(*)` isn't a single expression
```

## Parsing Example
Here's an example of a simple guessing game, and how it should be parsed:
```text
# Simple guessing game
; = secret RANDOM
; = guess + 0 PROMPT
  OUTPUT IF (? secret guess) "correct!" "wrong!"
```
```text
[;]
 ├──[=]
 │   ├──[secret]
 │   └──[RANDOM]
 └──[;]
     ├──[=]
     │   ├──[guess]
     │   └──[+]
     │       ├──[0]
     │       └──[PROMPT]
     └──[OUTPUT]
         └──[IF]
             ├──[?]
             │   ├──[secret]
             │   └──[guess]
             ├──["correct!"]
             └──["wrong!"]
```

## EBNF
If you are familiar with [EBNF](https://en.wikipedia.org/wiki/Extended_Backus%E2%80%93Naur_form), the following is standard Knight's EBNF in its entirety (where all repetition operators match greedily):
```ebnf
(* A program is exactly one expression, with optional trailing comments/whitespace *)
program := expr {blank} ;

(* An expression may be surrounded by parenthesis *)
expr := {blank} '(' expr {blank} ')'
      | {blank} bare_expr
      ;

blank := WHITESPACE
       | '#' , {NON_NEWLINE}
       ;

bare_expr := identifier
           | integer
           | string
           | nullary
           | unary      expr
           | binary     expr expr
           | ternary    expr expr expr
           | quaternary expr expr expr expr
           ;

(* Simple values *)
identifier := LOWER , {LOWER | DIGIT} ;
integer    := DIGIT , {DIGIT} ;
string     := "'" , {NON_SINGLE} , "'"
            | '"' , {NON_DOUBLE} , '"'
            ;

(* Functions *)
nullary    := "@"
            | ("T" | "TR" | "TRU" | "TRUE")
            | ("F" | "FA" | "FAL" | "FALS" | "FALSE")
            | ("N" | "NU" | "NUL" | "NULL")
            | ("P" | "PR" | "PRO" | "PROM" | "PROMP" | "PROMPT")
            | ("R" | "RA" | "RAN" | "RAND" | "RANDO" | "RANDOM")
            ;

unary      := ":" | "!" | "~" | "," | "[" | "]"
            | ("B" | "BL" | "BLO" | "BLOC" | "BLOCK")
            | ("C" | "CA" | "CAL" | "CALL")
            | ("Q" | "QU" | "QUI" | "QUIT")
            | ("D" | "DU" | "DUM" | "DUMP")
            | ("O" | "OU" | "OUT" | "OUTP" | "OUTPU" | "OUTPUT")
            | ("L" | "LE" | "LEN" | "LENG" | "LENGT" | "LENGTH")
            | ("A" | "AS" | "ASC" | "ASCI" | "ASCII")
            ;

binary     := "+" | "-" | "*" | "/" | "%" | "^"
            | "<" | ">" | "?" | "&" | "|" | ";" | "="
            | ("W" | "WH" | "WHI" | "WHIL" | "WHILE")
            ;

ternary    := ("I" | "IF")
            | ("G" | "GE" | "GET") ;

quaternary := ("S" | "SE" | "SET") ;

LOWER := "_" | "a" | "b" | "c" | "d" | "e" | "f" | "g" | "h"
       | "i" | "j" | "k" | "l" | "m" | "n" | "o" | "p" | "q"
       | "r" | "s" | "t" | "u" | "v" | "w" | "x" | "y" | "z"
       ;

DIGIT := "0" | "1" | "2" | "3" | "4"
       | "5" | "6" | "7" | "8" | "9"
       ;

NON_SINGLE  := ? any character except single quote (') ? ;
NON_DOUBLE  := ? any character except double quote (") ? ;
WHITESPACE  := ? space (0x20, i.e. ' ') ?
             | ? tab (0x09, i.e. '\t') ?
             | ? carriage return (0x0d, i.e. '\r') ?
             | ? newline (0x0a, i.e. '\n') ?
             ;

NON_NEWLINE := ? any character except newline ? ;
```

> [!NOTE]
> Like everything else in Knight, implementations are free to expand upon the syntax if they want
> to—they just need to be cautious and ensure they still parse strictly compliant Knight programs.

## <a name=expression-nesting-depth></a> Expression Nesting Depth
Knight implementations are required to be able to parse, at a minimum, programs with an expression nesting depth of 256. This means that branches of expressions can only nest so deeply. Here's an example:
```knight
;             # <-- depth = 1
    OUTPUT    # <-- depth = 2
        +     # <-- depth = 3
            4 # <-- depth = 4
            5 # <-- depth = 4
    :         # <-- depth = 2
        DUMP  # <-- depth = 3
            6 # <-- depth = 4
```
This depth is strictly just the depth of expressions at parse-time, and has no effect on runtime semantics whatsoever (but also see [Call Stack Depth](#call-stack-depth))—so parentheses and comments do not count towards it.

It is considered **undefined behaviour** for a Knight program's source code to have a nesting depth over this limit.

> [!WARNING]
> This nesting depth includes the [`:`](#fn-noop) function: While most implementations will treat it as whitespace, strictly compliant Knight programs cannot rely on this fact, and must count `:` as part of the nesting depth. Put another way, ``knight -e "$(printf %256s '' | tr ' ' :)1"`` is **undefined behaviour**.

# Types
Knight only has a handful of types: [Integer](#integer), [String](#string), [Boolean](#boolean), [Null](#null), [List](#list), and [Block](#block). All types in Knight are **immutable**, including strings and lists.

## Context Overview
Many functions in Knight have contexts defined on them: They will automatically coerce their arguments from one type to another. For example, [`OUTPUT`](#fn-output) always coerces its argument into a string.

The following is a rough overview of all the conversions. See each type's "Contexts" section for more details.

| Conversion From \ To | [Integer](#integer)     | [String](#string)                   | [Boolean](#boolean) | [List](#list)    |
|----------------------|-------------------------|-------------------------------------|---------------------|------------------|
| [Integer](#integer)  | _itself_                | (normal int->string conversion)     | nonzero?            | digits (**undefined** if negative) |
| [String](#string)    | &lt;like C's `atoi`&gt; | _itself_                            | nonempty?           | individual chars |
| [Boolean](#boolean)  | `0`/`1`                 | `"false"`/`"true"`                  | _itself_            | **undefined**    |
| [List](#list)        | list length             | list [joined](#fn-power) by newline | nonempty?           | _itself_         |
| [Null](#null)        | `0`                     | `""`                                | `false`             | empty list       |
| [Block](#block)      | **undefined**           | **undefined**                       | **undefined**       | **undefined**    |

## Evaluation of Types
All builtin types in Knight (i.e. Integer, String, Boolean, Null, and List) when evaluated, should return themselves. This is in contrast to variables and functions, which may return different values each time they're evaluated.

## <a name=integer></a> Integer
In Knight, only integral numbers exist—all functions which might return non-integral numbers are simply truncated (look at each functions' respective definitions for details on what exactly truncation means in each case).

### <a name=integer-bounds></a> Minimum Required Bounds
All implementations must be able to represent all integers within the range `-2147483648 .. 2147483647`, inclusive on both sides. (These are the bounds for 32-bit signed integers using 2's complement.) Implementations are free to support larger, and smaller integers (for example, by using a 64 bit integer), however this is the bare minimum.

> [!TIP]
> Implementations are only required to support up to 32 bit integers, but can go beyond.

Note that all mathematical operations in Knight that would cause over/underflow for integers is considered **undefined behaviour**. This allows for implementations to freely use larger integer sizes and not have to worry about wraparounds.

### <a name=integer-contexts></a> Contexts
(See [here](#evaluation-contexts) for more details on contexts.)

- **Integer**: In integer contexts, the integer itself is simply returned.
- **String**: In string contexts, integers are converted to their base-10 representation. Negative integers should have a `-` prepended to the beginning of the string (positive integers shouldn't get `+`). For example, `0 -> "0"`, `123 -> "123"`, and `~12 -> "-12"`.
- **Boolean**: In boolean contexts, zero becomes `false`, and all other integers (ie nonzero) become `true`.
- **List**: In list contexts, the digits of the integer should be returned order of most significant to least significant. For example, `DUMP +@123` prints `[1, 2, 3]`. Converting negative integers to a list is **undefined behaviour**.

## <a name=string></a> String
Strings in Knight are like strings in most other languages, albeit a bit simpler: They're immutable (like all types within Knight), and are _only_ required to be able to represent a [specific subset of ASCII](#required-encoding). Implementations are free to support more characters (e.g. all of ASCII, or Unicode), but this is not required.

### <a name=string-bounds></a> String Length Bounds
While rare in practice, it is **undefined behaviour** for Knight programs to attempt to create strings with a length larger than [the maximum value for integers](#integer-bounds). (Thus, `LENGTH string` will always have a well-defined result.)

### <a name=string-contexts></a> Contexts
(See [here](#evaluation-contexts) for more details on contexts.)

- **Integer**: (This is roughly equivalent to C's `atoi`). To convert a string to an integer, the following is done: (1) strip all leading [whitespace](#whitespace), (2) an optional `+` or `-` may occur (3) take as many ascii digits as possible, stopping at the first non-digit or end of string. Interpret those digits as an integer literal, negating it if `-` occurred. If no digits are found, return zero. In regex terms, this is `/^\s*([-+]?\d*)/`. Note that if the resulting integer is out of bounds for what the integer type can handle, it is **undefined behaviour**.
- **String**: In string contexts, the string itself is returned.
- **Boolean**: In boolean contexts, only empty strings are `false`. All other strings (ie nonempty) are `true`, including things like `"0"`.
- **List**: In list contexts, the characters of the string should be returned, with each element of the list being a string containing just that character. (For example, `DUMP +@"abc"` prints `["a", "b", "c"]`.)

## <a name=boolean></a> Boolean
The boolean type in Knight has two variants: `false` and `true`. These two values are used to indicate truthiness within Knight, and is the type that's converted to within boolean contexts.

### <a name=boolean-contexts></a> Contexts
(See [here](#evaluation-contexts) for more details on contexts.)

- **Integer**: In integer contexts, `false` becomes `0` and `true` becomes `1`.
- **String**: In string contexts, `false` becomes `"false"` and `true` becomes `"true"`.
- **Boolean**: In boolean contexts, the boolean itself is simply returned.
- **List**: Converting a boolean to a list is **undefined behaviour**.

## <a name=null></a> Null
The `null` type is used to indicate the absence of a value within Knight, and is the return value of some functions (such as `OUTPUT` and `WHILE`). While it does have conversions defined for all contexts, no conversions _into_ `null` exist.

### <a name=null-contexts></a> Contexts
(See [here](#evaluation-contexts) for more details on contexts.)

- **Integer**: In integer contexts, null becomes `0`.
- **String**: In string contexts, null becomes an **empty string** (notably, not `"null"`, as some languages do).
- **Boolean**: In boolean contexts, null becomes `false`.
- **List**: In list contexts, null becomes an empty list.

## <a name=list></a> List
Lists are the only container type defined in Knight. Like most runtime languages, lists in Knight are heterogeneous—that is, the same list must be able to hold multiple types (e.g. both an integer and a string). Additionally, like strings, lists are entirely immutable: All operations that would normally modify a list in other languages simply returns a new list in Knight. Lastly, a list is a datatype with an order; ie, list elements retain the order in which they are. (e.g. `[ list` should always give you the same element for nonempty lists).

While rare in practice, it is **undefined behaviour** for Knight programs to attempt to create lists with a length larger than [the maximum value for integers](#integer-bounds). (Thus, `LENGTH list` will always have a well-defined result.)

### <a name=list-contexts></a> Contexts
(See [here](#evaluation-contexts) for more details on contexts.)

- **Integer**: In integer contexts, lists return their length.
- **String**: In string contexts, lists should have their elements converted to a string, with a newline inserted between each element. (This is the same as calling the [`^` operator](#fn-power) with a newline as the second argument). Because of this, an empty list becomes an empty string, and a list of just one element becomes just that element's string value. As [Block](#block)s have no String conversion defined, it is **undefined behaviour** to convert a list to a string if it contains any blocks.
- **Boolean**: In boolean contexts, empty lists return `false`, and all other (i.e. nonempty) lists return true.
- **List**: In list contexts, the list itself is simply returned.

### Undefined operations for Lists containing Blocks
Because [Block](#block)s have very few operations defined on them, it is considered **undefined behaviour** to use a list that contains a block (or contains a list that contains a block, etc.) in any of the following functions, regardless of whether it would be accessed or not:

- As the sole argument to [`DUMP`](#fn-dump), as blocks do not have a `DUMP` format
- As the sole argument to [`OUTPUT`](#fn-output), as blocks don't have a string conversion defined.
- As the second argument to [`+`](#fn-add), when the first is a string, as blocks don't have a string conversion defined.
- As either argument to [`^`](#fn-power), as blocks don't have a string conversion defined.
- As either the first or second argument to [`?`](#fn-equals), [`<`](#fn-less-than), or [`>`](#fn-greater-than), as you cannot compare/check for equality of `BLOCK`s, even if the block would never be compared. For example, `? (+ ,1 ,BLOCK foo) (+ ,0 ,BLOCK foo)` is **undefined behaviour**, because even though `1 != 0` (and thus no further checking of arguments is required), you still are comparing lists with blocks in them.
- As the fourth argument to [`SET`](#fn-set), when the first argument is a string, as blocks don't have a string conversion defined.

Every other operation on Lists (such as [`+`](#fn-add) where the first argument is a list, [`[`](#fn-head), etc) is permitted.

### List Literals
Due to Knight's fixed-arity syntax, base Knight does not have list literals (although there's [an extension](#ext-list-literal) to add it in). There's generally three ways to create lists in Knight:
```knight
# Way 1, automatic coercion by adding something to `@`
+@123   # => [1, 2, 3]
+@"abc" # => ["a", "b", "c"]

# Way 2, adding "boxed" elements together:
+ (+ ,1 ,2) ,3 # => [1, 2, 3]
+ ,TRUE ,FALSE # => [true, false]

# Way 3 (a variant of 2), doing some form of iteration:
; = list @
: WHILE > 100 list # until the list is 100 elements long
	: = list + list ,LENGTH list # add the length of the list to it.
```

## <a name=block></a> Block
The black sheep of Knight's types, the Block type is created in exactly one way: The return value of the `BLOCK` function. Blocks are used to delay execution of a piece of code until later, which acts as sort of a poor-man's function. The only way to execute a block's body is through the `CALL` function, which accepts only a single argument: the block to execute. Blocks do not take arguments, as all arguments are global variables.

### <a name=block-contexts></a> Contexts
The Block type does not have any contexts defined. Attempting to coerce a Block into anything results in **undefined behaviour**.

### Valid functions for Blocks
Because blocks aren't allowed to be used in any contexts, there's only a handful of places they may be used. Attempting to use them anywhere else is considered **undefined behaviour**.

- The sole argument to [`:`](#fn-noop), [`BLOCK`](#fn-block) itself (ie `BLOCK BLOCK ...`), [`CALL`](#fn-call), and [`,`](#fn-box).
- The second argument to [`=`](#fn-assign), [`&`](#fn-and), [`|`](#fn-or), or [`WHILE`](#fn-while)
- Either argument of [`;`](#fn-then)
- Either the second or third argument of [`IF`](#fn-if)

Notably, functions like [`?`](#fn-equals) and [`DUMP`](#fn-dump) do not require you to handle blocks at all.

# Variables
All variables in Knight are global and last for the duration of the program; there are no function-local variables. This means that once a variable is assigned a value, the variable should be accessible at any point for the duration of the program. Also, like most runtime languages, variables are not typed—you can assign a string to a variable that previously held a block.

Implementations are only required to support variables between 1 and 127 characters long, however they may choose to support longer. As is described in the [variable parsing](#parsing-variables) section, names must conform to the regex `/[a-z_][a-z0-9_]{0,126}/`.

### Possible optimizations for Variables
Note that while technically you're required to both have every variable accessible at all times _and_ able to be assigned every type, Knight supports no form of introspection or runtime evaluation (without optional extensions such as `EVAL` or `VARIABLE`). That is, there's no way at runtime to dynamically assign/lookup a variable. So, if you can prove that a variable is unused after a certain point, or is only assigned a specific type, you should feel free to perform optimizations.

## Variable Evaluation
When evaluated, the variable must return the value previously assigned to it, unevaluated. That is, if you say had `= foo BLOCK (QUIT 1)` beforehand and later on evaluated `foo`, it should return the block, and _not_ quit the program. Note that it's possible for multiple variables to be associated with the same object within Knight (e.g. `= foo (= bar ...)`).

It's considered **undefined behaviour** to attempt to evaluate a variable when it hasn't been assigned a value yet.

# Functions
Every function in Knight has a predetermined arity—there are no variadic functions.

Unless otherwise noted, all functions will _evaluate_ their arguments beforehand. This means that `+ a b` should fetch the value of `a`, the value of `b`, and then add them together, and should _not_ attempt to add a literal identifier to another literal identifier (which doesn't even make sense).

All arguments _must_ be evaluated in order (from left to right)—functions such as `;` rely on this.

As mentioned before, any operators which would return an integer outside of the implementation-supported integer range, the return value is undefined. (i.e. integer overflow is an undefined operation.)

## Evaluation Contexts
Certain functions impose certain contexts on their arguments, coercing other types to the required type. (See each type's coercion contexts for their exact semantics.) The following are the contexts used within this document:

- `string`:      The argument must be evaluated, and then converted to a [String](#string).
- `boolean`:     The argument must be evaluated, and then converted to a [Boolean](#boolean).
- `integer`:     The argument must be evaluated, and then converted to an [Integer](#integer).
- `list`:        The argument must be evaluated, and then converted to a [List](#list).
- `coerced`:     The argument must be evaluated, and will then be coerced within the function itself.
- `unchanged`:   The argument must be evaluated, and passed unchanged.
- `unevaluated`: The argument must not be evaluated at all before being passed.

Some functions also express their arguments via `{...}` (eg `ASCII {string,integer}`). This is just a convenience to see what types are valid at a glance, and should be interpreted as `unchanged`.

## <a name=nullary-fns></a> Nullary (arity 0)
### <a name=fn-true></a> `TRUE`
The function `TRUE` returns the true boolean value.

As discussed in the [Literal Functions](#literal-functions) section, `TRUE` may either be interpreted as a function of arity 0, or a literal value—they're equivalent. See the section for more details.

#### Example
```knight
DUMP TRUE #=> true
```

### <a name=fn-false></a> `FALSE`
The function `FALSE` returns the false boolean value.

As discussed in the [Literal Functions](#literal-functions) section, `FALSE` may either be interpreted as a function of arity 0, or a literal value—they're equivalent. See the section for more details.

#### Example
```knight
DUMP FALSE #=> false
```

### <a name=fn-null></a> `NULL`
The function `NULL` returns the null value.

As discussed in the [Literal Functions](#literal-functions) section, `NULL` may either be interpreted as a function of arity 0, or a literal value—they're equivalent. See the section for more details.

#### Example
```knight
DUMP NULL #=> null
```

### <a name=fn-empty-list></a> `@`
The function `@` returns the empty list.

As discussed in the [Literal Functions](#literal-functions) section, `@` may either be interpreted as a function of arity 0, or a literal value—they're equivalent. See the section for more details.

#### Example
```knight
DUMP @ #=> []
```

### <a name=fn-prompt></a> `PROMPT`
The prompt function reads a line (terminated either by `\n` or end of file being reached, whichever is first) from standard in. Before returning the line any trailing `\n` should be removed, as well as a trailing `\r` (in regex terms, `/\r?\n?$/` should be removed.) If there's nothing left to read from stdin (i.e. end of file was reached before reading anything), `NULL` should be returned instead. Implementations should be able to read lines of any length, up to the [maximum required size for strings](#string-bounds).

It is considered **undefined behaviour** for there to be a problem reading a line from stdin (e.g, it's closed, permission issues, etc., but _not_ if EOF was reached—see the previous line).

It is considered **undefined behaviour** if the line that's read in contains any characters that [are not supported in Knight](#required-encoding).

#### Examples
Examples of how `PROMPT` functions (input (with escapes) on the left, result on the right):
```text
hello\n           #=> "hello"
hello\r\n         #=> "hello"
hello\r\r\n       #=> "hello\r"
hello\rworld\r\n  #=> "hello\rworld"
hello\r\r\r<eof>  #=> "hello\r\r"
hello<eof>        #=> "hello"
<eof>             #=> null
```

### <a name=fn-random></a> `RANDOM`
This function must return a (pseudo-) random integer between 0 and—at a minimum—32767 (`0x7fff`). Implementations are free to return a larger random integer if they desire; however, all random integers must be zero or positive.

Note that `RANDOM` _should_ return different integers between subsequent calls and program executions, although this isn't strictly verifiable by virtue of how random integers work. Regardless, implementations should attempt to use a somewhat unique seed for every program run (e.g. a simple `srand(time(NULL))` is sufficient).

#### Examples
```knight
DUMP RANDOM        #=> 15503
DUMP (% RANDOM 10) #=> 9
```

## <a name=unary-fns></a> Unary (arity 1)

### <a name=fn-noop></a> `: unchanged`
A no-op: Simply returns its value unchanged (after executing it).

As discussed in the [Other Blank Characters](#other-blank-characters) section, `:` may either be interpreted as a function of arity 1 or whitespace.

#### Examples
```knight
: DUMP + 1 2       #=> 3
DUMP : + 1 2       #=> 3
: DUMP : + : 1 : 2 #=> 3
::::::: DUMP + 1 2 #=> 3
```

### <a name=fn-block></a> `BLOCK unevaluated`
Unlike nearly every other function in Knight, the `BLOCK` function does _not_ execute its argument: Instead, it returns a [Block](#block), that when [`CALL`](#fn-call)ed later on, will actually evaluate the argument. This is the only way for Knight programs to get unevaluated blocks of code, which can be used for delayed execution.

The `BLOCK` function is intended to be used to create user-defined "functions". However, there's no way to pass arguments to blocks, and so Knight programs that wish to pass arguments must use global variables. See examples below.

(Implementation Note: For most implementations, `BLOCK` can be implemented as just returning its argument, and `CALL` evaluates its argument to get the block, then evaluates the block's body.)

See the [Block type](#block) for exact semantics of how to use `BLOCK`'s return value.

#### See Also
The [Local Variables](#ext-local-variables) and [Methods](#ext-methods) extensions, for implementations that want to try their hand making `BLOCK`s easier to use.

#### <a name=fn-block-examples></a> Examples
Blocks defer execution
```knight
; = random_0_to_9 BLOCK (% RANDOM 10)
; OUTPUT CALL random_0_to_9 #=> 3
: OUTPUT CALL random_0_to_9 #=> 5
```
For implementations that support matching `()`, they're useful to ensure `BLOCK`s contain exactly one statement:
```knight
; = get_name BLOCK (
	; OUTPUT "What is your name?"
	: PROMPT
)

# This would fail:
# ; = get_name BLOCK (
# 	; OUTPUT "What is your name?"
# ) # <-- oops, forgot `PROMPT`

: OUTPUT + "Hello, " (CALL get_name)

```
To pass arguments to blocks, you need to use global variables
```knight
; = max BLOCK
   : IF (< a b) b a

; = a 3
; = b 4
: OUTPUT + "maximum of a and b is: " (CALL max)
```
Blocks can contain anything, not just functions
```knight
; = foo BLOCK bar
; = true BLOCK TRUE
; = four BLOCK 4

; = bar (CALL true)
; OUTPUT CALL foo # => true
; = bar (CALL four)
: OUTPUT CALL foo # => 4
```

### <a name=fn-call></a> `CALL {block}`
The pair to [`BLOCK`](#fn-block), `CALL` evaluates whatever `BLOCK` was given.

Just as [`BLOCK`](#fn-block) delays the execution of its argument, `CALL` should "resume execution" of the argument, evaluating as if the `BLOCK` were defined at the call site.

Calling this function with anything other than [`BLOCK`](#fn-block)'s return value is considered **undefined behaviour**.

#### <a name=call-stack-depth></a> Call Stack Depth
While vanilla Knight does not have any concept of a "stackframe" (no local variables/parameters, no `return`, etc.), implementations must be able to support at least **1024** recursive `CALL`s (though they're welcome to support more).

It is **undefined behaviour** for a Knight program to run `CALL` when there are 1024 previous `CALL`s waiting for their executed argument to return.

Here's an example:
```knight
# A program to recursively call itself
; = recursive BLOCK
	: & (= n (- n 1))
		: CALL recursive

; = n 1024 # If this were increased to 1025, it would be undefined behaviour
: CALL recursive
```

#### Examples
See [`BLOCK`'s examples](#fn-block-examples)

### <a name=fn-quit></a> `QUIT integer`
Stops the entire Knight program with the given status code.

It is **undefined behaviour** if the given status code is not within 0 to 127, inclusive. (However, since it is undefined behaviour, implementations are free to accept status codes outside this range.)

#### Examples
```knight
QUIT 12    # => exit with status 12
QUIT 0     # => exit with status 0
QUIT "127" # => exit with status 127
QUIT ~1    # undefined behaviour
QUIT 128   # undefined behaviour
```

### <a name=fn-output></a> `OUTPUT string`
Writes its argument (converted to a string) to standard out, flushes standard out, and then returns `null`.

Normally, a newline should be written after `string` (which should also flush stdout on most systems). However, if the string ends with a backslash (`\`), the backslash is _not written to stdout_, and trailing newline is suppressed.

It is considered **undefined behaviour** if any problems arise when writing to or flushing stdout (e.g. it's closed, permission issues, etc.).

#### Examples
```knight
# normal string
; OUTPUT "foo"
; OUTPUT "" # empty string also writes newline
; OUTPUT "bar"
foo

bar
# no trailing newline
; OUTPUT "foo\"
; OUTPUT "bar"
foobar
# With a string ending in `\n`
; OUTPUT "foo
"
; OUTPUT "bar"
foo

bar
```

### <a name=fn-dump></a> `DUMP {integer,boolean,null,string,list}`
Writes a debugging representation of its argument to stdout, then returns its evaluated argument.

This function is also used by the unit testing framework to ensure that implementations conform to the Knight specifications.

This function writes the following to stdout, _without a trailing newline_:

- **`Integer`**: Its string representation.
- **`Boolean`**: Its string representation.
- **`Null`**: Just `null`.
- **`String`**: A `"`, followed by the contents of the string, and ended with another `"`. The contents of the string should be written verbatim, except for the following replacements (or any additional ones implementations may decide on for representing characters outside Knight's character set):
	- tab (`0x09`): `\t`
	- newline (`0x0A`): `\n`
	- carriage return (`0x0D`): `\r`
	- backslash (`0x5C`): `\\`
	- double quote (`0x22`): `\"`
- **`List`**: A `[`, followed by the `DUMP`ing of each element within the list. A `, ` (comma _and_ then space) should be added between elements, but not at the end. A closing `]` should be written when done.
- **All other types**: **undefined behaviour**

Like [`OUTPUT`](#fn-output), it's **undefined behaviour** if there's any issues writing to stdout.

Unlike `OUTPUT`, it is not required for this function to flush stdout, however implementations may do so if they wish.

#### Examples
```knight
DUMP 3  #=> 3
DUMP ~3 #=> -3

DUMP TRUE  #=> true
DUMP FALSE #=> false
DUMP NULL  #=> null

DUMP 'hello'            #=> "hello"
DUMP 'hel"lo'           #=> "hel\"lo"
DUMP "hel'lo"           #=> "hel'lo"
DUMP '\"'               #=> "\\\""
DUMP '<carriage return>
<tab>'                  #=> "\r\n\t"

DUMP @       #=> []
DUMP ,3      #=> [3]
DUMP ,,,3    #=> [[[3]]]
DUMP ,"[]"   #=> ["[]"]
DUMP +@123   #=> [1, 2, 3]
DUMP +@'\\3' #=> ["\\", "\\", "3"]
```

### <a name=fn-length></a> `LENGTH list`
Returns the length of the argument when converted to a list.

Note: The length of strings is the same as the length of their list coercion, as the list coercion returns a list of the chars in the string.

As Booleans do not have list conversions, it's **undefined behaviour** to pass a boolean to this function.

#### Examples
```knight
LENGTH NULL      # => 0
LENGTH 1234      # => 4
LENGTH ~1234     # => undefined behaviour; negative int -> list is UB
LENGTH "hello!"  # => 6
LENGTH @         # => 0
LENGTH (*,0 100) # => 100
LENGTH TRUE      # => undefined behaviour; bool -> list is undefined
LENGTH FALSE     # => undefined behaviour; bool -> list is undefined
```

### <a name=fn-not></a> `! boolean`
Returns the logical negation of its argument: truthy values become `false`, and falsey values become `true`.

#### Examples
```knight
!TRUE # => false
!1234 # => false
!""   # => true
!,0   # => false
```

### <a name=fn-negate></a> `~ integer`
Converts the argument to an integer, then negates it. Note that this is numeric negation (i.e. like unary `-` in other languages) and _not_ bitwise negation.

#### Examples
```knight
~38               # => -38
~0                # => 0
~(- 1 2)          # => 1
~~5               # => 5
~TRUE             # => -1
~,123             # => -1
~(-~2147483647 1) #=> undefined (max integer is 2147483647)
```

### <a name=fn-ascii></a> `ASCII {integer,string}`
The return value of this function depends on its first argument's type:

- **`Integer`**: Interprets it as an ASCII codepoint, and returns a string containing just that character. It is **undefined behaviour** if the codepoint is not [in the encoding](#required-encoding).
- **`String`**: Converts and returns the first character's ASCII numerical equivalent. It is **undefined behaviour** for the string to be empty.
- **All other types**: **undefined behaviour**

Implementations may feel free to extend `ASCII` to go beyond ASCII and even support Unicode. However, this is not required.

#### Examples
```knight
ASCII 38 # => "&"
ASCII 59 # => ";"
ASCII 10 # => <newline>
ASCII 19 # undefined (19 isn't valid)

ASCII "H"     # => 72
ASCII "HELLO" # => 72
ASCII "
" # => 10
ASCII "" # undefined (empty isn't valid)
```

### <a name=fn-box></a> `, unchanged`
This function returns a list containing just its argument. In Python terms, `lambda x: [x]`.

#### Examples
```knight
,1   # => [1]
,,"" # => [[""]]
,,@  # => [[[]]]
```

### <a name=fn-head></a> `[ {string,list}`
The return value of this function depends on its first argument's type:

- **`String`**: Returns a string of just first character. It is **undefined behaviour** for the string to be empty.
- **`List`**: Returns the first element of the list. It is **undefined behaviour** for the list to be empty.
- **All other types**: **undefined behaviour**

#### Examples
```knight
["h"      # => "h"
["hello"  # => "h"
[""       # => undefined, empty string

[,1       # => 1
[(+@1234) # => 1
[@        # => undefined, empty list.
```

### <a name=fn-tail></a> `] {string,list}`
The return value of this function depends on its first argument's type:

- **`String`**: Returns a string with everything _but_ the first character. It is **undefined behaviour** for the string to be empty.
- **`List`**: Returns a list with everything _but_ the first element. It is **undefined behaviour** for the list to be empty.
- **All other types**: **undefined behaviour**

#### Examples
```knight
]"h"      # => ""
]"hello"  # => "ello"
]"aaaaa"  # => "aaaa"
]""       # => undefined, empty string

],1       # => empty list
](+@1234) # => [2, 3, 4]
](+@1111) # => [1, 1, 1]
]@        # => undefined, empty list.
```

## <a name=binary-fns></a> Binary (arity 2)
### <a name=fn-add></a> `+ {integer,list,string} coerced`
The return value of this function depends on its first argument's type:

- **`Integer`**: The second argument is coerced to an integer, and added to the first.
- **`String`**: The second argument is coerced to a string, and concatenated with the first.
- **`List`**: The second argument is coerced to a list, and concatenated with the first.
- **All other types**: **undefined behaviour**.

#### Examples
```knight
+ "2a" 3         # => "2a3"
+ 3 "2a"         # => 5
+ @ "abc"        # => ["a", "b", "c"]
+ (+@12) 34      # => [1, 2, 3, 4]
+ (+@12) ,(+@34) # => [1, 2, [3, 4]]
```

### <a name=fn-subtract></a> `- {integer} coerced`
The return value of this function depends on its first argument's type:

- **`Integer`**: The second argument is coerced to an integer, and then subtracted from the first.
- **All other types**: **undefined behaviour**

#### Examples
```knight
- 3 "2a" #=> 1
- ~1 4   #=> -5
```

### <a name=fn-multiply></a> `* {integer,string,list} coerced`
The return value of this function depends on its first argument's type:

- **`Integer`**: The second argument is coerced to an integer, and multiplied with the first.
- **`String`**: The second argument is coerced to an integer, and then the first is repeated that many times. It is **undefined behaviour** if the second argument is negative.
- **`List`**: The second argument is coerced to an integer, and then the first is repeated that many times. It is **undefined behaviour** if the second argument is negative.
- **All other types**: **undefined behaviour**

#### Examples
```knight
* 3 "2a"  # => 6
* 3 FALSE # => 0
* "2a" 3  # => "2a2a2a"
* (,1) 5  # => [1, 1, 1, 1, 1]
* (,1) 0  # => empty list
* "2a" ~3 # undefined, negative length
* (,1) ~1 # undefined, negative length
```

### <a name=fn-divide></a> `/ {integer} coerced`
The return value of this function depends on its first argument's type:

- **`Integer`**: The second argument is coerced to an integer, and then divided from the first. Non-whole results must be rounded towards zero. It is **undefined behaviour** for the second argument to be zero.
- **All other types**: **undefined behaviour**

#### Examples
```knight
/ 7 3    # => 2
/ ~5 2   # => -2
/ 5 "-3" # => -1
/ 1 0    # undefined
```

### <a name=fn-remainder></a> `% {integer} coerced`
The return value of this function depends on its first argument's type:

- **`Integer`**: The second argument is coerced to an integer, and then the remainder of `<arg1> / <arg2>` (rounding towards zero) is returned. It is **undefined behaviour** for the second argument not to be a strictly positive integer, or the first to not be zero or positive.
- **All other types**: **undefined behaviour**

#### Examples
```knight
% 7 3    # => 1
% 10 5   # => 0
% 5 10   # => 5
% 7 0    # undefined, 0 is not positive
% 7 ~2   # undefined, -2 is not positive
% ~7 2   # undefined, -7 is not positive
```

### <a name=fn-power></a> `^ {integer,list} coerced`
The return value of this function depends on its first argument's type:

- **`Integer`**: The second argument is coerced to an integer, and then the first integer is raised to the power of the second integer. Note that `^ 0 0` should return `1`. It is **undefined behaviour** for the second argument to be negative.
- **`List`**: The second argument is coerced to a string. Then, each element of the list is converted to a string and concatenated together, with the second argument being inserted between adjacent elements. This is known as the "join" operator in other languages.

#### Examples
```knight
^ 0 0   #=> 1
^ 0 1   #=> 0
^ 2 0   #=> 1
^ ~5 9  #=> -1953125
^ 10 10 # undefined, too large
^ 10 ~1 # undefined, negative exponent

^ @ "!"       #=> "", joining empty list yields nothing
^ ,12 "!"     #=> "12", no elements to separate
^ (+@123) "!" #=> "1!2!3"
```

### <a name=fn-less-than></a> `< {integer,string,boolean,list} coerced`
The return value of this function depends on its first argument's type:

- **`Integer`**: Coerces the second argument to an integer, then returns whether the first is smaller than the second.
- **`String`**: Coerces the second argument to a string, and then returns whether the first is lexicographically smaller than the second. See [Comparing Strings](#comparing-strings) for details on lexicographical comparisons.
- **`Boolean`**: Coerces the second argument to a boolean, and returns whether the first is false and the second is true.
- **`List`**: Coerces the second argument to a list, and then compares each element of the two sequentially, returning whether the first argument is smaller. See [Comparing Lists](#comparing-lists) for details on list comparisons.
- **All other types**: **undefined behaviour**.

#### <a name=comparing-strings></a> Comparing Strings
Lexicographical comparisons should find the first non-equivalent character in each string and compare them based on their ASCII value (e.g. in `abcd` and `abde`, `c` and `d` would be compared), returning `true` if the first argument's character is smaller. If both strings have equivalent characters, then this function should return whether the first string has a smaller size than the second.

#### <a name=comparing-lists></a> Comparing Lists
To compare lists, perform the following operations:
1. Coerce the second argument into a List.
2. Compare corresponding elements from left to right using `>` and `<`. If an element in the first list is smaller than its counterpart, the first list is smaller; if the element is larger, then the first list is larger. If neither comparison is true, continue to the next pair.
3. Compare only as many pairs as there are elements in the shorter list of the two. If all compared pairs are equal, the shorter list is smaller, and if they have equal lengths then neither is smaller.

Note that it is **undefined behaviour** for either list to contain a [Null](#null) or a [Block](#block), regardless of whether they're actually compared (which can happen when earlier elements were marked as unequal).

#### Examples
```knight
< 1 0      # => false
< 1 "4"    # => true
< "A" "a"  # => true, ascii `"a"` is larger.
< "a" "a0" # => true, `"a"` has smaller length.
< "A" "a0" # => true, `"A" < "a"`
< FALSE 0  # => false
< FALSE 2  # => true
< TRUE x   # => always false regardless of `x`
< @ x      # => always true for non-empty x
< ,1 ,2    # => true, 1 < 2
< +@13 ,2  # => true, 1 < 2
< ,10 ,"2" # => false, since `10 > 2` (`"2"` is coerced)
```

### <a name=fn-greater-than></a> `> {integer,string,boolean,list} coerced`
The return value of this function depends on its first argument's type:

- **`Integer`**: Coerces the second argument to an integer, then returns whether the first is larger than the second.
- **`String`**: Coerces the second argument to a string, and then returns whether the first is lexicographically larger than the second. See [Comparing Strings](#comparing-strings) for details on lexicographical comparisons.
- **`Boolean`**: Coerces the second argument to a boolean, and returns whether the first is true and the second is false.
- **`List`**: Coerces the second argument to a list, and then compares each element of the two sequentially, returning whether the first argument is larger. See [Comparing Lists](#comparing-lists) for details on list comparisons.
- **All other types**: **undefined behaviour**.

#### Examples
```knight
> 1 0      # => true
> 1 "4"    # => false
> "a" "A"  # => true, ascii `"a"` is larger.
> "a" "a0" # => false, `"a"` has smaller length.
> "A0" "a" # => false, `"A" < "a"`
> TRUE 1   # => false
> TRUE 0   # => true
> FALSE x  # => always false regardless of `x`
> @ x      # => always false regardless of `x`
> ,1 ,2    # => false, 1 < 2
> +@13 ,2  # => false, 1 < 2
> ,10 ,"2" # => true, since `10 > 2` (`"2"` is coerced)
```

### <a name=fn-equals></a> `? {integer,string,boolean,null,list} unchanged`
Unlike nearly every other function in Knight, this one does not automatically coerce its arguments—instead, it checks to see if arguments are the same type _and_ value. For example, `1` is equivalent to neither `"1"` nor `TRUE`.

This function is only valid for the "basic types" (`Integer`, `String`, `Boolean`, `Null`, and `List`). Notably, it is **undefined behaviour** for either argument to be a `Block`.

When comparing `List`s of elements, each element should be compared themselves via `?` (i.e. deep structural equality). Thus `? (,1) (,"1")` should be false, since `? 1 "1"` is false.

#### Examples
```knight
? 1 2        # => false
? ~0 0       # => true
? "1" "1 "   # => false
? FALSE NULL # => false
? NULL NULL  # => true
? ,@ ,,@     # => false
```

### <a name=fn-and></a> `& unchanged unevaluated`
This function acts similar to `&&` in some loosely-typed languages: If the first argument (after being evaluated) is falsey, it is returned directly. However, if it is truthy, the second argument is evaluated and returned.

Unlike most functions, `Block`s can be passed as the second argument to `&`.

#### Examples
```knight
& 0 (QUIT 1)   # => 0
& "hi" "there" # => "there"
& TRUE ""      # => ""
& @ 4          # => []
```

### <a name=fn-or></a> `| unchanged unevaluated`
This function acts similar to `||` in some loosely-typed languages: If the first argument (after being evaluated) is truthy, it is returned directly. However, if it is falsey, the second argument is evaluated and returned.

Unlike most functions, `Block`s can be passed as the second argument to `|`.

#### Examples
```knight
| 2 (QUIT 1)   # => 2
| "hi" "there" # => "hi"
| TRUE ""      # => true
| @ 4          # => 4
```

### <a name=fn-then></a> `; unchanged unchanged`
This function simply returns its second argument (after evaluating them both because of the `unchanged` context). Its entire purpose is to act as a "sequencing" function, where the first argument's value can be discarded.

Unlike most functions, `Block`s can be passed as either argument to `;`.

_Note that using `:` as the last function in a chain of `;`s can look visually appealing. See the example below_

#### Examples
```knight
; = x 3 OUTPUT x # prints 3
OUTPUT ; = x 3 x # also prints 3

# simple factorial
; = i 10
; = prod 1
; WHILE i
	; = prod (* prod i)
	: = i (- i 1)
: OUTPUT prod #=> prints out 3628800
```

### <a name=fn-assign></a> `= <special> unchanged`
If the first argument is not a [variable](#variables), it is considered **undefined behaviour**. (However, see the entirely optional [assign to strings](#ext-assign-to-strings) extension.)

This function evaluates the second argument, and then both assigns it to the variable in the first argument and returns it. This is the only way to update variables within Knight.

Unlike most functions, `Block`s can be passed as the second argument to `=`.

#### Examples
```knight
= a 3       # => 3 (a is 3)
* (= a 4) a # => 16 (a is 4)
= a = b 3   # => 3 (a and b are both three; assignments can be chained)
= "a" 4     # undefined, `"a"` isn't a variable
```

### <a name=fn-while></a> `WHILE unevaluated unevaluated`
This function should evaluate the second argument as long as the first argument evaluates to a truthy value. After the first argument becomes falsey, `null` should be returned.

Note that, unlike most programming languages, Knight does not have a builtin way to "`continue`" or "`break`" from a loop. The only way a `WHILE` stops is once its condition becomes false. (However, see the highly optional [Control flow](#ext-control-flow) extension if you want to attempt adding them in.)

#### Examples
```knight
# simple factorial
; = i 10
; = prod 1
; WHILE i
	; = prod (* prod i)
	: = i (- i 1)
: OUTPUT prod #=> prints out 3628800

# look through a string for the first digit
; = string "hello, th3re, world!"
; = index 0
; = found FALSE
; WHILE & !found (< index LENGTH string)
	; = chr GET string index 1
	: IF & (< '/' chr) (< chr ':')
		: = found TRUE      # if true, "break"
		: = index + index 1 # if false
: OUTPUT IF found
	(+ "the first digit occurs at index " index)
	"no digit was found"
```

## <a name=ternary-fns></a> Ternary (arity 3)
### <a name=fn-if></a> `IF boolean unevaluated unevaluated`
If the first argument is truthy, this function will evaluate and return the second argument. However, if it's falsey, it will evaluate and return the third argument.

Unlike most functions, `Block`s can be passed as either the second or third argument to `IF`.

#### Examples
```knight
IF @ "nonempty" "empty"    # => "empty"
IF 1 2 3                   # => 2
IF FALSE QUIT 1 "!"        # => "!"; it won't quit.
IF "0" TRUE QUIT 1         # => true
```

### <a name=fn-get></a> `GET {string,list} integer integer`
The return value of this function depends on its first argument's type:

- **`String`**: Returns a substring starting at the second argument with a length of the third argument. Indexing starts at `0`. It is **undefined behaviour** for either the second or third arguments to be negative, or their sum to be larger than the length of the string.
- **`List`**: Returns a sublist starting at the second argument with a length of the third argument. Indexing starts at `0`. It is **undefined behaviour** for either the second or third arguments to be negative, or their sum to be larger than the length of the list.
- **All other types**: **undefined behaviour**.

To put it in plainer terms, `GET` is used to get the substring/sublist at the range `[start, start+length)`, with it being **undefined behaviour** for any part of the range to not be fully contained within the original list.

#### Examples
```knight
GET "" 0 0       # => ""
GET "abcde" 2 2  # => "cd"
GET "abcde" 2 0  # => ""
GET "abcde" 5 1  # => undefined, `5+1 > length("abcde")`
GET "abcde" 5 0  # => "" (`5 <= length("abcde")`)
GET "abcde" 4 1  # => "e"
GET "abcde" ~1 1 # => undefined, negative start
GET "abcde" 1 ~1 # => undefined, negative length

GET @ 0 0          # => empty list
GET (+@12345) 2 2  # => list of 3 then 4
GET (+@12345) 2 0  # => empty list
GET (+@12345) 5 1  # => undefined, `5+1 > length(+@12345)`
GET (+@12345) 5 0  # => empty list (`5 <= length(+@12345)`)
GET (+@12345) 4 1  # => list of just 5
GET (+@12345) ~1 1 # => undefined, negative start
GET (+@12345) 1 ~1 # => undefined, negative length
```

## <a name=quaternary-fns></a> Quaternary (arity 4)
### <a name=fn-set></a> `SET {string,list} integer integer coerced`
The return value of this function depends on its first argument's type:

- **`String`**: Returns a new string where the substring of the first argument, starting at the second argument with length of the third argument, is replaced by the fourth argument coerced to a string. It is **undefined behaviour** for either the second or third arguments to be negative, or their sum to be larger than the length of the string.
- **`List`**: Returns a new list where the sublist of the first argument, starting at the second argument with length of the third argument, is replaced by the fourth argument coerced to a list. It is **undefined behaviour** for either the second or third arguments to be negative, or their sum to be larger than the length of the list.
- **All other types**: **undefined behaviour**.

To put it in plainer terms, `SET` is used to replace the substring/sublist at the range `[start, start+length)` with the fourth argument, with it being **undefined behaviour** for any part of the range to not be fully contained within the original list.

#### Examples
```knight
SET "" 0 0 "Hello"  # => "Hello"
SET "abcd" 2 1 "!"  # => "ab!d" (replaces)
SET "abcd" 2 0 "!"  # => "ab!cd" (inserts before index `2`)
SET "abcd" 1 2 TRUE # => "atrued" (replaces range)
SET "abcd" 0 2 @    # => "cd" (deletes range; @ to string is empty)
```

```knight
SET @ 0 0 "Hello"        # => list of "H", "e", "l", "l", and "o"
SET (+@1234) 2 1 ,9      # => list of 1, 2, 9, and 4 (replaces)
SET (+@1234) 2 0 "!"     # => list of 1, 2, "!", 3, and 4 (inserts before index `2`)
SET (+@1234) 1 2 (+@789) # => list of 1, 7, 8, 9, and 4 (replaces range)
SET (+@1234) 0 2 @       # => list of 3 and 4 (deletes range; @ is empty)
```

# Extensions
This section describes some _entirely optional_ extensions that Knight implementations could add. These are not at all required to be implemented, and are just some ideas for things implementations could add to make writing Knight more ~~enjoyable~~ bearable.

Again, **absolutely nothing described in this section is required by the Knight specifications**. Knight programs that want to be maximally portable shouldn't assume any of these are implemented.

Note that, aside from the `X` function, Knight reserves the right to use any upper case letter or symbol as a function name in future revisions of the specifications. (However, I don't see that happening.)

## <a name=ext-command-line-arguments></a> Command Line Arguments
While not strictly required, (because not every implementation language can access command-line arguments—such as Knight itself), there is a standardized set of command-line options that most Knight implementations follow:

- If two arguments are given, and the first is `-e`, interpret the second as a Knight program and execute it.
- If two arguments are given, and the first is `-f`, interpret the second as a path to a Knight program. Read the contents of that file, and then execute those.
- If no arguments are given, then print out a usage message (such as `usage: knight (-e 'expr' | -f <path>)`)
- Any other argument configuration is up to implementations to do what they want with.

Note that the Knight unit tester expects `-e 'expr'` to be defined, and you won't be able to use it without this.

### Alternatives
Some programming languages (such as AWK) are not able to be invoked with a simple `./knight -e 'OUTPUT "hi"'`, and require extra flags (eg AWK's `./knight.awk -- -e 'OUTPUT "hi"'`). If desired, you could simply make a wrapper shell file that executes your program, such as
```shell
#!/bin/sh
./knight.awk -- "$@"
```

Some languages don't have access to command line arguments at all (like Knight itself). In that case, you may want to try reading a single line from stdin as all the command line arguments. A wrapper script might look like:
```shell
#!/bin/sh
{ echo "$*"; cat; } | ./knight
```

## <a name=ext-handling-undefined-behaviour></a> Handling Undefined Behaviour
The Knight specs have a lot of undefined behaviour that leaves a lot up to implementations. However, this means that writing Knight programs has a lot of potential pitfalls. As such, you may want to catch some forms of undefined behaviour and exit gracefully.

Some forms may be easier than others: Division by zero is usually pretty easy to detect. But it may be inefficient or cumbersome to ensure that every string that's created is no longer than the maximum integer size. Implementations could pick and choose which ones they handle and which ones they don't.

## <a name=ext-functions></a> Functions
These extensions are simply additional functions implementations can define, or slightly modify how existing ones work.

### <a name=ext-x-function></a> The `X` Function.
The function `X` is explicitly reserved for extensions (especially functions): Knight will never use `X` for anything, and implementations are free to use it how they want.

Since its semantics are entirely implementation defined, it's possible to "overload" it. That is, unlike how `R`, `RAND`, `RAND_INT`, etc. are all the same function, implementations may choose to have different functions starting with `X`, e.g., `X_OPENFILE`, `X_READFILE`, `X_CLOSEFILE`.

### <a name=ext-variable></a> `VARIABLE string`: Dynamically look up variables
This function could convert its argument to a string, and then interpret it as a variable name and lookup that value.

#### Examples
```knight
; = ab 3
: OUTPUT VARIABLE + "a" "b" # prints out 3
```

### <a name=ext-assign-to-strings></a> Assign to strings within `=`
In base Knight, the only valid value for the first argument of `=` is a variable: Everything else is undefined behaviour. However, implementations could overload `=` so that if the first argument is not a bare variable name, they instead coerce the first argument to a string, and interpret it as a variable name instead.

If you want to get really fancy, you could also do destructuring assignment—if the first argument is a list, you convert the second argument to a list, and sequentially assign values.

#### Examples
```knight
# Normal assign to strings
; = (+ "a" "b") 3
: OUTPUT ab         #=> prints out 3

# assign to lists
; = (+@"ab") (+@12)
; OUTPUT a          # => prints out 1
: OUTPUT b          # => prints out 2
```

### <a name=ext-handle></a> `HANDLE unevaluated unevaluated`: Try-catch
If your implementation doesn't immediately abort for errors, you may want to look at a "try-catch" function: The first argument should be evaluated, and its value returned as normal. However, if any errors occurred during this time, the second argument should be evaluated, and its value returned instead. You may also want to set the exception to the variable `_err` for fun.

To implement this, you'll have to handle _some_ form of undefined behaviour (otherwise, there'd be no way to detect errors). Which ones you handle are up to you.

#### Examples
```knight
HANDLE (+1 2) 9 # => 3, because no errors occurred
HANDLE (/1 0) 9 # => 9, because division by zero occurred

# if you do the super-optional `_err` part
OUTPUT HANDLE (/ 1 0) _err # => prints out the division by zero error message
```

### <a name=ext-yeet></a> `YEET string`: Throw an exception
Instead of implementing the normal method of aborting with an error (`; OUTPUT "errmsg" QUIT 1`), implementations could opt for `YEET`ing an error. If implementations abort immediately, this could be similar to the normal method. However, if they have exceptions, this could be used in conjunction with [`HANDLE`](#ext-handle) to create a custom error framework.

#### Examples
```knight
YEET "oops" # => crash with the error message "oops"

; = double_even BLOCK
	: IF (% number 2)
		: YEET "not even"
	: * number 2

; = number +0 PROMPT
: HANDLE
	: OUTPUT +++"double " number " is " CALL double_even
	: OUTPUT +++"unable to double " number ":" _
```

### <a name=ext-use></a> `USE string`: Import other Knight files
In Knight, there is no way to import files whatsoever. This means that every single Knight program will be a single file, which can get unwieldy for larger programs. Implementations may want to implement a `USE` function, which would import files.

A few other ideas:

- Import path is relative from the `USE`ing file
- The `.kn` extension can be omitted (and would be inferred)
- Duplicate imports could be skipped
- Only accept static strings at the top of a file

#### Examples
```knight
# /code/knight/greet.kn
: = greet BLOCK
	: OUTPUT ++ greeting ", " place

# /code/knight/main.kn
; USE "/code/knight/greet.kn" # if no relative files
; USE "greet.kn"              # if relative files
; USE "greet"                 # if omit extension
# (Only import the file once if skipping duplicates)

; = greeting "Hello"
; = place "world"
: CALL greet
```

### <a name=ext-system></a> `` ` string unchanged``: Run a shell command and return its stdout

This extension would convert the first argument to a string and run it as a shell command, returning the stdout as a string. The second argument would be the stdin to the function; if it was `NULL`, the subprocess would inherit the stdin of the parent process.

Some other ideas:

- If the exit status is nonzero, return the integer exit status instead
- Set a variable called `stderr` to the standard error of the subshell

### <a name=ext-eval></a> `EVAL string`: Evaluate a string as Knight code
_This function was previously a required function; it is now an optional extension_

This function would convert its argument to a string, and then execute it as a Knight program. (Of course, the string should be valid Knight; if it wasn't, it'd be undefined behaviour.)

This function would act _as if_ its invocation were replaced by the contents of the string, e.g.:
```knight
; = a 3
; = bar "* a 4"
: OUTPUT + "a*4=" (EVAL bar)
```
should be equivalent to
```knight
; = a 3
; = bar "* a 4"
: OUTPUT + "a*4=" (* a 4)
```

## <a name=ext-syntactic-sugar></a> Syntactic Sugar
These extensions provide syntactic sugar for some common idioms in Knight

### <a name=ext-string-interpolation></a> `` X" ``-string literals
Working with strings in Knight is a bit of a pain: There are no escape sequences, and the only way to generate a larger string is through concatenation.
```knight
OUTPUT ++++greeting ", " name ", aged " age "!
How are you?"
```
Implementations could opt to allow for `` X" `` strings, which both include escape sequences _and_ perform string interpolation.

#### Example
```knight
OUTPUT X"{greeting}, {name}, aged {age}!\nHow are you?"
```

### <a name=ext-list-literal></a> `{ ... }`: List Literal
As you're probably aware, Knight doesn't have list literals: Instead you must use `,` to build up lists or `+@` only with strings and small integers.

Since Knight doesn't use `{` and `}`, implementations could use them as the delimiters for a list literal. However, since these symbols would be parsed differently than anything in vanilla Knight, this extension might not be possible for some host languages.

#### Examples
```knight
? ,1      {1}     # => true
? +@123   {1 2 3} # => true
? +,1,"a" {1 "a"} # => true
```

## <a name=ext-additional-types></a> Additional Types
These extensions are additional types implementations could define.

### <a name=ext-floats></a> Floats
Knight's only native number type is the [integer](#integer). Additionally, Knight does not use the `.` symbol at all. Implementations could introduce a float data type, using the `.` for float literals (eg `1.0`).

They could follow similar conversion rules as integers (such as adding something to a float converts the second argument to a float). One thing to be careful about is to not have `^` or `/` return floats if the first argument is an integer, as that'd make the implementation no longer spec compliant. Instead, you could overload `^` and `/` so that if the first argument is a float, the return value is a float.

#### Examples
```knight
OUTPUT 1.2           # prints 1.2
OUTPUT +0.1 123      # prints 123.1
OUTPUT / (+0.0 10) 4 # prints 2.5

# You could also use `XNAN` and `XINF` for constants
OUTPUT XINF # prints "Infinity" or something
OUTPUT XNAN # prints "NaN" or something
```

### <a name=ext-map></a> Maps
Knight doesn't have a builtin concept of map. While you can emulate them with lists of length-two lists, it's a bit kludgy to do. Implementations could define their own map type which could be more easily used.

Implementations could use, for example, the `{ key X: value ... }` syntax for map literals. (You could disambiguate this from list literals because the `value`s of a map would all begin with the `X:` operator).

#### Examples
```knight
{}                  # => empty map
{1 X: 2}            # => a map of just 1 to 2
{ # => a map of "hello" to "world" and 123 to 456.
	"hello" X: "world"
	123 X: 456
}
```

### <a name=ext-objects></a> Objects
Implementations could define an object type. You could go as complicated or simple as you like.

Some considerations:

- Add methods to objects
- Add static methods to the type
- Add inheritance
- Add multiple inheritance

## <a name=ext-changing-functionality></a> Changing Functionality
Unlike most other extensions, these may require significant modifications to a base vanilla implementation.

### <a name=ext-local-variables></a> Local Variables
In vanilla Knight, all variables are global: This means that if any `BLOCK` modifies a variable, it will affect any other block relying upon that. Implementations could provide support for local variables, which would allow for easier recursive functions.

See also the next extension, [Methods](#ext-methods).

### <a name=ext-methods></a> Methods
In Knight, all `BLOCK`s operate exclusively upon global variables, making it unwieldy to both pass arguments and write recursive functions.

Implementations could choose to implement a "method" type, which would be passed parameters as local variables: These variables would then not overwrite global variables with the same name, and wouldn't be visible to blocks/methods the method calls.

#### Examples
```knight
# Since `{` is not a part of the Knight spec, let's use it to
# define arguments if it's after `BLOCK`
; = greet BLOCK{greeting where}
	: ++ greeting ", " where

: OUTPUT CALL greet{"Hello" "world"}
```

### <a name=ext-control-flow></a> Control Flow
Vanilla Knight has absolutely no way to "exit early" from `WHILE` loops. As an extension, you could implement `XBREAK` and `XCONTINUE` functions, which would break/continue from the innermost loop.

Additionally, you may want to implement a `XRETURN` function to return early and even `XGOTO`/`XLABEL`.

Heck, you could even implement an `XFOR` or `XFOREACH` if you wanted.

## <a name=ext-extensibility></a> Extensibility
These extensions are more aimed towards implementations that intend to be libraries.

### <a name=ext-embedability></a> Embedability
_Most_ of Knight is self-contained, needing no interaction with the outside world, with a few exceptions: `OUTPUT`, `DUMP`, `PROMPT`, and `QUIT`. If writing a library, it may be prudent to make the behaviour of these commands customizable.

For example, instead of always routing `OUTPUT` to stdout, you could collect it in a string, which you'd return to the caller of your library later on.

`QUIT` is of special importance, as it is normally implemented with some form of `process.exit` function, which would _also_ exit the calling library. Instead, you could throw a `QuitError` with the status code or something.

### <a name=ext-native-functions></a> Register arbitrary native functions
Instead of only supporting the vanilla Knight functions (and any extensions you may have implemented), libraries may want to give the ability for users to register custom functions.

Some considerations:

- Do you only want to allow `X` functions (which would probably be the simplest, parsing-wise), or also "normal" functions?
- Are extension functions restricted to only undefined symbols, or can they override native functions too?

### <a name=ext-native-types></a> Register arbitrary native types
Instead of only supporting the vanilla Knight types (and any extensions you may have implemented), libraries may want to give the ability for users to use custom types.

For some implementations (such as those that use inheritance), this should be pretty simple: Just ensure the custom types inherit from some `Value` parent class. However for those that don't use inheritance, it may be a bit more involved.
