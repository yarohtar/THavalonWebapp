"""The proposal order: shown to everyone, changed by the host until the first
team is proposed.  Run: python -m pytest"""
import re

import pytest

from helpers import make_game
from test_admin import new_game, web     # noqa: F401  (fixture)
from thavalon import RuleError
from thavalon.state import Phase

ROLES = ["Merlin", "Percival", "Tristan", "Morgana", "Mordred"]


# ---- engine ----

def test_reorder_sets_proposers_round2_starter_and_lady():
    s, ctl = make_game(ROLES, lady=True)
    roles = dict(s.roles)
    ctl.reorder(["p3", "p1", "p4", "p0", "p2"])
    assert s.seating == ["p3", "p1", "p4", "p0", "p2"]
    assert s.first_proposers == ("p3", "p1") and s.round2_starter == "p4"
    assert s.lady_holder == "p1"               # the player before the round-2 starter
    assert s.roles == roles                    # roles don't move
    assert set(ctl.available_actions("p3")) == {"propose_first_round"}
    assert "propose_first_round" not in ctl.available_actions("p0")


def test_reorder_can_be_undone_and_only_before_the_first_proposal():
    s, ctl = make_game(ROLES)
    ctl.reorder(["p4", "p3", "p2", "p1", "p0"])
    assert ctl.undo_label() == "Changed the proposal order"
    ctl.undo()
    assert ctl.state.seating == ["p0", "p1", "p2", "p3", "p4"]
    s = ctl.state
    with pytest.raises(RuleError):
        ctl.reorder(["p0", "p1", "p2", "p3"])            # someone missing
    ctl.act("p0", "propose_first_round", team=["p0", "p1"])
    assert not s.can_reorder()
    with pytest.raises(RuleError):
        ctl.reorder(["p4", "p3", "p2", "p1", "p0"])


def test_round2_and_tiebreak_follow_the_new_order():
    s, ctl = make_game(ROLES)
    ctl.reorder(["p2", "p4", "p0", "p3", "p1"])
    ctl.act("p2", "propose_first_round", team=["p0", "p1"])
    ctl.act("p4", "propose_first_round", team=["p2", "p3"])
    for p, choice in zip(s.seating, ["p2", "p2", "p4", "p4", "p2"]):
        ctl.act(p, "vote_first_round", proposer=choice)
    assert s.current_quest.leader == "p2"
    for p in ("p0", "p1"):
        ctl.act(p, "play_card", card="Success")
    while s.phase != Phase.PROPOSING:
        for p in s.seating:
            if "ready" in ctl.available_actions(p):
                ctl.act(p, "ready")
    assert s.leader == "p0"


# ---- web ----

def is_rotation(seating, order):
    """The same order around the table, from any starting player."""
    i = seating.index(order[0])
    return seating[i:] + seating[:i] == list(order)


def order_of(page):
    m = re.search(r'class="order-strip".*?</div>', page, re.S)
    return re.findall(r'<span class="seat[^"]*"[^>]*>([^<]+)</span>', m.group(0))


def test_players_see_the_order_and_the_host_can_change_it(web):
    host, lobby, players = new_game(web)
    seating = lobby.current_game.controller.state.seating
    assert order_of(players["Ann"].get("/").get_data(as_text=True)) == seating
    page = host.get("/host").get_data(as_text=True)
    assert 'id="order-list"' in page and order_of(page) == seating

    uuid_of = {name: u for u, name in lobby.snapshot().items()}
    wanted = ["Eve", "Dan", "Cat", "Bob", "Ann"]
    r = host.post("/host/order", data={"order": [uuid_of[p] for p in wanted]})
    assert r.status_code == 200 and "Eve" in r.get_json()["html"]
    state = web.LOBBIES.get(lobby.id).current_game.controller.state
    assert state.seating == wanted and state.first_proposers == ("Eve", "Dan")
    panels = players["Ann"].get("/game/panels").get_json()
    assert order_of(panels["order"]) == wanted

    # After the first proposal the game keeps its order; the next game uses the new one.
    players["Eve"].post("/game/action", data={"action": "propose_first_round",
                                               "team": ["Eve", "Dan"]})
    host.post("/host/order", data={"order": [uuid_of[p] for p in reversed(wanted)]})
    lobby = web.LOBBIES.get(lobby.id)
    assert lobby.current_game.controller.state.seating == wanted
    host.post("/restart", data={"items": ["Merlin", "Percival", "Morgana", "Mordred"]})
    state = web.LOBBIES.get(lobby.id).current_game.controller.state
    assert is_rotation(state.seating, list(reversed(wanted)))


def test_order_before_the_game_and_on_the_wait_page(web):
    host, lobby, players = new_game(web, start=False)
    uuid_of = {name: u for u, name in lobby.snapshot().items()}
    assert "order-strip" not in players["Ann"].get("/").get_data(as_text=True)
    wanted = ["Cat", "Ann", "Eve", "Bob", "Dan"]
    host.post("/host/order", data={"order": [uuid_of[p] for p in wanted]})
    assert order_of(players["Ann"].get("/").get_data(as_text=True)) == wanted
    host.post("/restart", data={"items": ["Merlin", "Percival", "Morgana", "Mordred"]})
    lobby = web.LOBBIES.get(lobby.id)
    state = lobby.current_game.controller.state
    assert is_rotation(state.seating, wanted)
    assert lobby.current_game.proposers == state.seating[:3]
    # The host page lists the game's order.
    assert order_of(host.get("/host").get_data(as_text=True)) == state.seating
    # Every new game starts from a random player, keeping the order.
    starts = set()
    for _ in range(30):
        host.post("/restart", data={"items": ["Merlin", "Percival", "Morgana", "Mordred"]})
        seating = web.LOBBIES.get(lobby.id).current_game.controller.state.seating
        assert is_rotation(seating, wanted)
        starts.add(seating[0])
    assert len(starts) > 1
    # Shuffling goes back to random dealing.
    host.post("/host/order", data={"shuffle": "1"})
    lobby = web.LOBBIES.get(lobby.id)
    assert lobby.order is None
    assert sorted(lobby.current_game.controller.state.seating) == sorted(wanted)
