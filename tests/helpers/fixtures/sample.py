# Module-level comment
"""Module docstring (may or may not be captured as @comment.documentation
depending on grammar version)."""

import os


# Comment on its own
def add(a, b):
    # inline comment
    return a + b


def sub(a, b):
    """Function docstring."""
    return a - b


CONST = 42  # trailing comment
# Final standalone comment
