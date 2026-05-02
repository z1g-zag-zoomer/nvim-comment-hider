// Top-of-file line comment
/// Doc comment for the next item
/// (multi-line doc comment)
fn add(a: i32, b: i32) -> i32 {
    // Inline comment
    a + b
}

/* Block comment
   spanning multiple lines */
fn sub(a: i32, b: i32) -> i32 {
    a - b // trailing comment
}

const CONST: i32 = 42; // trailing const comment
// Final standalone comment
