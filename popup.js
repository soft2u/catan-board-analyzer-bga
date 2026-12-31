"use strict";

const analyze = document.getElementById("analyzeBtn");
const actionText = document.getElementById("actionText");
const sendLabel = actionText.textContent;
const statusNode = document.getElementById("status");
const importBoard = document.getElementById("importBoard");
const start = document.getElementById("start");

document.getElementById("showQr").addEventListener("click", () => {
  document.getElementById("androidQr").showModal();
});

// Host permissions expose tab.url on BGA. A missing URL can also mean
// the user has withheld site access. Do not read the board to detect a tab.
async function activeBgaTab() {
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  if (!Number.isInteger(tab?.id) || !tab.url) return null;

  const { protocol, hostname } = new URL(tab.url);
  const isBga = hostname === "boardgamearena.com" || hostname.endsWith(".boardgamearena.com");
  return protocol === "https:" && isBga ? tab.id : null;
}

function setStatus(text, isError = false) {
  statusNode.className = isError ? "error" : "";
  statusNode.textContent = text;
}

function sendBoard(tabId) {
  return new Promise((resolve, reject) => {
    chrome.tabs.sendMessage(tabId, { type: "ANALYZE_CURRENT_BOARD" }, response => {
      if (chrome.runtime.lastError) {
        reject(new Error("Refresh the BGA page and try again. Check that the extension has site access."));
      } else if (!response?.ok) {
        reject(new Error(response?.error || "Wait for the Catan board to load and try again."));
      } else {
        resolve();
      }
    });
  });
}

async function initPopup() {
  let tabId;
  try {
    tabId = await activeBgaTab();
  } catch {
    tabId = null;
    setStatus("Couldn’t check the current tab. Check site access and try again.", true);
  }

  if (tabId === null) {
    importBoard.hidden = true;
    start.hidden = false;
    return;
  }

  analyze.disabled = false;
  analyze.addEventListener("click", async () => {
    if (analyze.disabled) return;
    analyze.disabled = true;
    analyze.setAttribute("aria-busy", "true");
    actionText.textContent = "Reading board…";
    setStatus("");
    try {
      if (await activeBgaTab() !== tabId) {
        throw new Error("The active tab changed. Reopen the extension on your BGA board.");
      }
      await sendBoard(tabId);
      setStatus("Analytics opened.");
    } catch (error) {
      setStatus(error instanceof Error ? error.message : String(error), true);
    } finally {
      analyze.disabled = false;
      analyze.removeAttribute("aria-busy");
      actionText.textContent = sendLabel;
    }
  });
}

// The store artwork also embeds the markup outside an extension context.
if (globalThis.chrome?.tabs?.query) initPopup();
