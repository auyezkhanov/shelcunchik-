// Co-op host side. The game (scripts/autoload/coop.gd) calls NutMP.host(code) and polls
// NutMP.poll() every frame. A guest who opens join.html with the same code gets the host's
// picture as a video stream and sends back the inputs of the second Nutcracker.
// Signalling goes through the public PeerJS cloud; the game data itself is peer to peer.
window.NutMP = (function () {
	const PREFIX = "nutcracker-snow-";
	const FPS = 30;
	let peer = null;
	let conn = null;
	let status = "off"; // off | waiting | connected | error:<type>
	let input = [0, 0, 0, 0, 0]; // mx, my, fire, roll, build

	function reset() {
		conn = null;
		input = [0, 0, 0, 0, 0];
	}

	function host(code) {
		stop();
		status = "waiting";
		peer = new Peer(PREFIX + code);
		peer.on("error", (e) => { status = "error:" + e.type; });
		peer.on("disconnected", () => { if (peer && !peer.destroyed) peer.reconnect(); });
		peer.on("connection", (c) => {
			if (conn) { c.close(); return; } // one partner at a time
			conn = c;
			c.on("open", () => {
				status = "connected";
				const canvas = document.querySelector("canvas");
				peer.call(c.peer, canvas.captureStream(FPS));
			});
			c.on("data", (d) => {
				if (Array.isArray(d) && d.length === 5 && d.every((v) => typeof v === "number")) {
					input = d.map((v) => Math.max(-1, Math.min(1, v)));
				}
			});
			c.on("close", () => { reset(); status = "waiting"; });
			c.on("error", () => { reset(); status = "waiting"; });
		});
	}

	function stop() {
		if (peer) peer.destroy();
		peer = null;
		reset();
		status = "off";
	}

	function poll() {
		return status + "|" + input.join("|");
	}

	// The QR code of `text` as "size|0101..." (row by row), for the game to draw.
	function qr(text) {
		const q = qrcode(0, "M");
		q.addData(text);
		q.make();
		const n = q.getModuleCount();
		let bits = "";
		for (let r = 0; r < n; r++) for (let c = 0; c < n; c++) bits += q.isDark(r, c) ? "1" : "0";
		return n + "|" + bits;
	}

	function joinUrl(code) {
		return new URL("join.html?c=" + code, window.location.href).href;
	}

	return { host, stop, poll, qr, joinUrl };
})();
