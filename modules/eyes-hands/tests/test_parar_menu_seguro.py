"""Prova escondida (sem ecrã): parar o agente não mata o menu filho.

Cria um agente falso com dois filhos: um "menu" (cmdline com
MENU-VISAO-PC.ps1) e um ajudante uia-worker. kill_agent_only
tem de matar agente+ajudante e poupar o menu.
"""
import os
import subprocess
import sys
import time

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import parar_agente as pa

FAKE_AGENT = (
    "import subprocess,sys,time;"
    "subprocess.Popen([sys.executable,'-c',"
    "'import time;time.sleep(60) # MENU-VISAO-PC.ps1']);"
    "subprocess.Popen([sys.executable,'-c',"
    "'import time;time.sleep(60) # uia-worker.ps1']);"
    "time.sleep(60)"
)


def alive(pid):
    r = subprocess.run(["tasklist", "/FI", f"PID eq {pid}"],
                       capture_output=True, text=True,
                       encoding="utf-8", errors="replace",
                       creationflags=pa.CREATE_NO_WINDOW)
    return str(pid) in (r.stdout or "")


def main():
    agent = subprocess.Popen([sys.executable, "-c", FAKE_AGENT],
                             creationflags=pa.CREATE_NO_WINDOW)
    time.sleep(3)
    rows = pa._process_table()
    kids = pa._descendants(rows, agent.pid)
    menu = [p for p, c in kids if "menu-visao-pc" in c]
    helper = [p for p, c in kids if "uia-worker" in c]
    assert menu and helper, f"filhos nao criados: {kids}"
    killed, spared = pa.kill_agent_only(agent.pid)
    time.sleep(1)
    result = {
        "agente_morto": not alive(agent.pid),
        "ajudante_morto": not alive(helper[0]),
        "menu_vivo": alive(menu[0]),
        "killed": killed, "spared": spared,
    }
    print(result)
    subprocess.run(["taskkill", "/PID", str(menu[0]), "/F"],
                   capture_output=True, creationflags=pa.CREATE_NO_WINDOW)
    assert result["agente_morto"] and result["ajudante_morto"] \
        and result["menu_vivo"], "FALHOU"
    print("PASS parar nao fecha menu")


if __name__ == "__main__":
    main()
