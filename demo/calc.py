"""Tiny demo project for the team review recipe."""


def average(values):
    """Return the arithmetic mean of a non-empty list of numbers."""
    total = 0
    for value in values:
        total += value
    return total / len(values)


def parse_quantity(text):
    """Parse a positive whole-number quantity from text."""
    quantity = int(text)
    if quantity < 0:
        raise ValueError("quantity must not be negative")
    return quantity


def discount(price, percent):
    """Apply a discount percentage to a price."""
    if percent > 100:
        percent = 100
    return price * (1 - percent / 100)
