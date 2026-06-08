# Lesson 2 — The Nix Language

> A small, pure, lazy functional language whose only job is to describe builds and configs. ~6 things to learn. Practice live in `nix repl` (exit with `:q`).

## The core mental shift

**Everything is an expression that evaluates to a value.** No statements, no `for`, no `return`, no mutation, no reassignment. A `.nix` file is *one expression*. A whole NixOS config is *one expression*. Think computable JSON / spreadsheet formula, not a script.

```nix
1 + 2                       # → 3
"hello" + " world"          # → "hello world"  (+ concatenates strings)
3 > 2                       # → true
if 2 > 1 then "yes" else "no"   # if is an EXPRESSION → else is mandatory
```

### Primitive types

| Type | Example |
|---|---|
| int / float | `42`, `3.14` |
| string | `"hi"`, or multi-line `''...''` |
| bool | `true` / `false` |
| null | `null` |
| **path** | `./foo` — file paths are a first-class type |

## 1. Attribute sets `{ }` — the heart of Nix

Like a JS object / Python dict, but:

- **`=` not `:`** between key and value.
- **Every pair ends with `;`** — including the last (the #1 beginner typo).
- Keys are bare identifiers: `name`, not `"name"` (quotes allowed for odd keys).
- Unordered; the REPL prints keys alphabetically.

```nix
{ name = "afnan"; age = 30; }          # an attr set
{ name = "afnan"; }.name               # → "afnan"   (access with .)
{ user = { name = "afnan"; }; }.user.name   # nested + dotted path
```

Two operators you'll use constantly:

```nix
{ a = 1; b = 2; } // { b = 99; c = 3; }   # merge, right wins → { a=1; b=99; c=3; }
{ a = 1; } ? a                            # has-attribute → true
{ a = 1; }.b or "none"                    # default if missing → "none"
```

`rec` — a self-referencing set (plain sets can't see their own fields):

```nix
rec { width = 10; area = width * width; }   # → { area = 100; width = 10; }
```

> **A flake, a home-manager config, a NixOS system — all just one big nested attribute set.** Configuring Nix = building attribute sets.

## 2. `let ... in` — local bindings

Scoped, order-independent, like `const`:

```nix
let
  x = 10;
  y = 20;
in x + y          # → 30
```

## 3. Functions — `arg: body`

A colon. No `function`, no parens, no `return`. Call by juxtaposition (arg after the function):

```nix
x: x + 1          # a function
(x: x + 1) 5      # call → 6
x: y: x + y       # multi-arg = currying (function returning a function)
```

**Attribute-set arguments** — the important pattern (like named/keyword args):

```nix
{ name, age ? 0, ... }: name
```

- `age ? 0` — default value
- `...` — allow & ignore extra keys

> `{ config, pkgs, ... }: { ... }` **IS every NixOS / home-manager / nix-darwin module.** Just a function taking a set (with defaults, ignoring extras) that returns a config set. Once this clicks, modules stop being magic.

## 4. Lists — space-separated, NO commas

```nix
[ 1 2 3 ]
[ "a" "b" pkgs.nodejs_22 ]
```

Operations come from libraries, not syntax:

```nix
builtins.length [ 1 2 3 ]          # → 3
builtins.elemAt [ 10 20 30 ] 1     # → 20
map (x: x * 2) [ 1 2 3 ]           # → [ 2 4 6 ]
builtins.filter (x: x > 1) [ 1 2 3 ]
```

## 5. `inherit` — shorthand

`inherit x;` means `x = x;`. `inherit (src) a b;` means `a = src.a; b = src.b;`.

```nix
let name = "afnan"; age = 30; in
{ inherit name age; }     # → { age = 30; name = "afnan"; }
```

## 6. `with` — dump a set into scope

```nix
with pkgs; [ nodejs_22 python312 git ]   # instead of pkgs.nodejs_22 pkgs.python312 ...
```

Convenient in package lists; overuse hurts readability (you lose track of where names come from).

## 7. Strings — interpolation + multi-line

```nix
"${name} is cool"      # ${} interpolates strings/paths (ints need toString)
''
  multi-line text.
  Common leading indentation is stripped — why shell scripts in Nix look clean.
''
```

## 8. `import` + paths — splitting files

```nix
import ./other.nix                 # evaluate a file, return its value
import ./mod.nix { inherit pkgs; } # if the file is a function, call it with args
```

How large configs split across files: each file is an expression (often a function); you `import` and wire them together.

## 9. The standard library

- **`builtins.*`** — baked into Nix: `toString`, `map`, `readFile`, `fetchurl`, `getEnv`, …
- **`pkgs.lib.*`** (a.k.a. `nixpkgs.lib`) — the real stdlib: `lib.mkIf`, `lib.optionals`, `lib.mapAttrs`, list/string/attr helpers. You'll lean on `lib` constantly in modules.

## 10. Derivations — the payoff

Everything builds toward these (Lesson 0's core idea, in code). You rarely write raw `derivation`; you use builders:

```nix
pkgs.stdenv.mkDerivation {
  pname = "myapp";
  version = "1.0";
  src = ./.;
  buildPhase = "make";
  installPhase = "mkdir -p $out/bin; cp myapp $out/bin";
}
```

`$out` = the `/nix/store/<hash>-myapp-1.0/` output path this build produces. A package = a function returning `mkDerivation`. `mkShell` (dev shells) = a thin wrapper making a throwaway derivation whose only job is to put `packages` on your `PATH`.

## Reading a flake with new eyes — every token is now known

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";   # attr set, string value
  outputs = { self, nixpkgs }:                                  # a FUNCTION taking a set
    let system = "aarch64-darwin";                              # let..in binding
        pkgs = nixpkgs.legacyPackages.${system};                # attr access + interpolation
    in {                                                         # returns an attr set
      devShells.${system}.default = pkgs.mkShell {              # nested attr path + function call
        packages = [ pkgs.nodejs_22 pkgs.python312 ];          # a list (no commas)
      };
    };
}
```

No magic left — that's the goal of this lesson.

## Resources

- Nix language tutorial (hands-on): https://nix.dev/tutorials/nix-language
- Language reference: https://nixos.org/manual/nix/stable/language/
- builtins reference: https://nixos.org/manual/nix/stable/language/builtins
- noogle (search `lib`/`builtins` functions): https://noogle.dev/
- A tour of Nix (interactive, in-browser): https://nixcloud.io/tour/
