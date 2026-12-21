"""Treadmills from PR #15, mounted in the local frame of all twelve homes."""
import math
from city_blocks import Deck
from market import item, label, dock_angle, NEON

INK, DECK, RAIL, WHITE = "152439", "395371", "6989A1", "E1F5FF"
def action(key, name, verb, title):
    props = (f'<string name="ActionText">{verb}</string><string name="ObjectText">{title}</string>'
             '<float name="HoldDuration">0.35</float><float name="MaxActivationDistance">7</float>'
             '<bool name="RequiresLineOfSight">false</bool><bool name="ClickablePrompt">true</bool>'
             '<token name="KeyboardKeyCode">101</token><bool name="AutoLocalize">false</bool>')
    return item("ProximityPrompt", name, key + "/use", props)


def treadmill(letter):
    # Belt.LookVector is also the runner's facing. Put the display towards
    # the exit and keep the rear step clear of the shelter and the fork.
    machine = Deck("Treadmill_"+letter, -dock_angle(letter)+math.pi, -307, 16.5)
    p, mint = machine.part, "63FFCA"
    p("Stand",0,.27,0,6,.4,9,DECK,solid=True)
    p("Belt",0,.56,0,4.7,.2,8.6,INK,solid=True,
      child=action(machine.key,"Train","Bắt đầu tập","Máy chạy bộ "+letter))
    for n in range(8):
        p("Tread",0,.675,n-3.5,4.4,.03,.12,RAIL)
    for side in (-1,1):
        p("Runner",2.65*side,.6,0,.56,.4,9,WHITE)
        p("Stripe",2.65*side,.83,0,.18,.06,8.5,mint,NEON)
        p("Arm",2.6*side,2.6,-3,.35,4.2,.55,RAIL)
        p("Grip",2.6*side,3.6,-1.4,.43,.42,3.6,INK)
        p("Key",1.8*side,3.88,-2.55,.8,.32,.26,mint if side==1 else "F98253",NEON)
    p("Dashboard",0,4.7,-3.2,6.2,2.6,.75,INK,solid=True)
    p("Readout",0,5,-2.69,5.8,1.3,.09,DECK,child=label(machine.key,"THỂ LỰC",mint,aspect=5.8/1.3))
    for j in range(10):
        p("Level",-.99+j*.22,3.9,-2.78,.14,.27,.1,mint,NEON)
    return machine.xml()


def training():
    return item("Folder","Training","training",children="".join(treadmill(u) for u in "ABCDEFGHIJKL"))
