"""Tiny demo project inventory module for the team review recipe."""

STOCK = {}


def add_stock(name, count):
    STOCK[name] = STOCK.get(name, 0) + count


def take_stock(name, count):
    """Remove count items from stock and return True on success."""
    if STOCK.get(name, 0) >= count:
        STOCK[name] = STOCK.get(name, 0) - count
        return True
    return False


def find_item(name):
    """Find an item by name."""
    for key in STOCK:
        if key == name.lower():
            return key
    return None
