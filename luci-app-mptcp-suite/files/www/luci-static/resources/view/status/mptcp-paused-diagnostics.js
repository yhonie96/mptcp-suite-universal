"use strict";
"require view";
"require rpc";

var readStatus = rpc.declare({ object: 'mptcp-paused-diagnostics', method: 'status', reject: true });
var testDns = rpc.declare({ object: 'mptcp-paused-diagnostics', method: 'dns', reject: true });

return view.extend({
    handleSave: null,
    handleSaveApply: null,
    handleReset: null,

    load: function() {
        return readStatus().catch(function() { return null; });
    },

    render: function(data) {
        var unknown = _('Tidak tersedia');
        var states = {
            paused: _('Jeda'), not_paused: _('Penanda jeda tidak ada'),
            running: _('Berjalan'), not_running: _('Tidak berjalan'),
            resolved: _('Mendapat alamat IP'), nxdomain: 'NXDOMAIN',
            sinkhole: _('Alamat sinkhole terdeteksi'),
            inconclusive: _('Tidak dapat disimpulkan'), unavailable: unknown
        };
        var result = E('p', { 'aria-live': 'polite' }, _('Belum diuji'));
        var button = E('button', { 'type': 'button', 'class': 'btn' }, _('Uji DNS lokal'));
        button.addEventListener('click', function() {
            button.disabled = true;
            result.textContent = _('Menguji DNS lokal…');
            testDns().then(function(dns) {
                dns = dns || {};
                result.textContent = 'example.com: ' + (states[dns.normal] || unknown) +
                    '; pangleglobal.com: ' + (states[dns.blocked] || unknown);
            }).catch(function() {
                result.textContent = _('Uji DNS gagal dijalankan.');
            }).then(function() { button.disabled = false; });
        });
        var s = data || {};
        var rows = [
            [_('Mode suite'), states[s.mode]],
            [_('Monitor failover'), states[s.monitor]],
            [_('Link WAN utama'), s.primary],
            [_('Link WAN cadangan'), s.secondary],
            [_('Rute biasa ke 8.8.8.8'), s.plain],
            [_('Rute mark 0x102 ke 8.8.8.8'), s.marked],
            [_('Status failover terakhir di log'), s.event === 'primary' ? _('Utama') : s.event === 'secondary' ? _('Cadangan') : unknown]
        ];
        return E('div', {}, [
            E('h2', {}, _('Diagnostik Mode Jeda')),
            E('p', {}, _('Status link dan lookup rute tidak membuktikan akses internet. Nilai dibaca terpisah dan dapat berbeda saat perpindahan rute. Muat ulang halaman untuk mengambil status terbaru.')),
            data ? '' : E('p', {}, _('Status router gagal dibaca.')),
            E('dl', {}, rows.reduce(function(nodes, row) {
                nodes.push(E('dt', {}, row[0]), E('dd', {}, document.createTextNode(typeof row[1] === 'string' && row[1] ? row[1] : unknown)));
                return nodes;
            }, [])),
            E('h3', {}, _('DNS dan adblock')),
            E('p', {}, _('Uji ini memakai DNS lokal router, bukan resolver setiap klien. Alamat sinkhole hanya dikenali untuk alamat nol atau loopback.')),
            button, result
        ]);
    }
});
