pragma Singleton

import Quickshell
import Quickshell.Services.Mpris

Singleton {
    // The playing player, else any that has a song
    readonly property MprisPlayer player: {
        const players = Mpris.players.values.filter(p => p.trackTitle);
        return players.find(p => p.isPlaying) ?? players[0] ?? null;
    }
}
