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

def test_reorder_changes_only_the_cycle():
    s, ctl = make_game(ROLES, lady=True)
    roles = dict(s.roles)
    ctl.reorder(["p3", "p1", "p4", "p0", "p2"])
    assert s.seating == ["p3", "p1", "p4", "p0", "p2"]
    # The first-round proposers and the round-2 starter don't move.
    assert s.first_proposers == ("p0", "p1") and s.round2_starter == "p2"
    assert s.leader == "p2"
    assert s.lady_holder == "p0"               # the player before the round-2 starter
    assert s.roles == roles                    # roles don't move
    assert "propose_first_round" in ctl.available_actions("p0")
    assert "propose_first_round" not in ctl.available_actions("p3")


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


def test_later_rounds_follow_the_new_order():
    s, ctl = make_game(ROLES)
    ctl.reorder(["p3", "p1", "p4", "p0", "p2"])
    ctl.act("p0", "propose_first_round", team=["p0", "p1"])
    ctl.act("p1", "propose_first_round", team=["p2", "p3"])
    for p in s.seating:
        ctl.act(p, "vote_first_round", proposer="p0")
    for p in ("p0", "p1"):
        ctl.act(p, "play_card", card="Success")
    while s.phase != Phase.PROPOSING:
        for p in s.seating:
            if "ready" in ctl.available_actions(p):
                ctl.act(p, "ready")
    assert s.leader == "p2"                    # the round-2 starter
    ctl.act("p2", "propose", team=["p0", "p1", "p2"])
    for p in s.seating:
        ctl.act(p, "vote", approve=False)
    assert s.leader == "p3"                    # next after p2 in the new order (wraps)


# ---- web ----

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
    proposers = lobby.current_game.proposers
    state = web.LOBBIES.get(lobby.id).current_game.controller.state
    assert state.seating == wanted
    assert [*state.first_proposers, state.round2_starter] == proposers
    panels = players["Ann"].get("/game/panels").get_json()
    assert order_of(panels["order"]) == wanted

    # After the first proposal the game keeps its order; the next game uses the new one.
    first = state.first_proposers[0]
    players[first].post("/game/action", data={"action": "propose_first_round",
                                               "team": ["Eve", "Dan"]})
    host.post("/host/order", data={"order": [uuid_of[p] for p in reversed(wanted)]})
    lobby = web.LOBBIES.get(lobby.id)
    assert lobby.current_game.controller.state.seating == wanted
    host.post("/restart", data={"items": ["Merlin", "Percival", "Morgana", "Mordred"]})
    state = web.LOBBIES.get(lobby.id).current_game.controller.state
    assert state.seating == list(reversed(wanted))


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
    assert state.seating == wanted
    # The proposers are random players, whatever the order.
    proposers = set()
    for _ in range(30):
        host.post("/restart", data={"items": ["Merlin", "Percival", "Morgana", "Mordred"]})
        game = web.LOBBIES.get(lobby.id).current_game
        assert game.controller.state.seating == wanted
        proposers.add(tuple(game.proposers))
    assert len(proposers) > 5
    # Shuffling goes back to random dealing.
    host.post("/host/order", data={"shuffle": "1"})
    lobby = web.LOBBIES.get(lobby.id)
    assert lobby.order is None
    assert sorted(lobby.current_game.controller.state.seating) == sorted(wanted)
