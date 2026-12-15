# picoruby-uart_midi

UART/Serial MIDI transport layer for PicoRuby.

Generic UART-based MIDI transport. Speaks classic 5-pin MIDI DIN at
31250 baud by default; the third arg lets you override the baud for
chips like the SAM2695 that speak MIDI over a non-standard rate. Use
`picoruby-midi` for high-level MIDI operations (note triggering, clock,
input dispatch).

## Usage

```ruby
require 'midi'
require 'uart_midi'

uart = UART_MIDI.new(17, 18)            # tx_pin, rx_pin (MIDI DIN)
device = MIDI::Device.new(uart)
device.note_on(60, 100)
sleep 1
device.note_off(60)
```

TX-only (no RX wiring):

```ruby
uart = UART_MIDI.new(17, -1)            # rx_pin = -1 disables RX
```

Custom baud (rare; for non-standard MIDI peripherals):

```ruby
uart = UART_MIDI.new(13, -1, 38400)     # tx_pin, rx_pin, baud
```

## API

### Methods

- `UART_MIDI.new(tx_pin, rx_pin, baud = 0)` - Initialize UART MIDI; baud
  defaults to 31250 (standard MIDI DIN) when 0 or omitted
- `transport_id` - Its bit in the transport registry
  (`picoruby-midi_transport`), what `picoruby-midi` routes by: whichever
  bit was free when the driver came up (none is reserved), 0 before
- `send_packet(cable, cin, midi1, midi2, midi3)` - Send one USB-MIDI
  format 4-byte packet (cable is ignored — UART has a single channel)
- `connected?` - Returns true once the UART driver is initialized
- `status` - `NOT_INITIALIZED`, `READY`, or `ERROR`
- `device_info` - Hash with `:baud_rate`, `:uart_num`, `:tx_pin`, `:rx_pin`
- `start_input` / `stop_input` / `input_running?` - Control the RX
  background task (no-op if `rx_pin == -1`)

## picoruby-midibase transport

Without `picoruby-midi`, the UART can be a `picoruby-midibase` transport:
`getevent` / `putevent` / `handle`, a `MIDIBASE::Router` source and sink.
The adapter is in `mrblib_midibase/`, not `mrblib/` (a build without
picoruby-midibase has no `MIDIBASE` to include); mruby only, as
picoruby-midibase is. Add it in the build config:

```ruby
conf.gem github: 'kirikak2/picoruby-uart_midi' do |spec|
  spec.add_dependency 'picoruby-midibase'
  spec.rbfiles << "#{spec.dir}/mrblib_midibase/uart_midi_midibase.rb"
end
```

```ruby
din = UART_MIDI.new(17, 18)   # also takes time_signature: / max_sysex_bytes:
router = MIDIBASE::Router.new
router.connect(:din, synth)
Task.new { loop { router.emit(:din, din.getevent) } }
din.putevent(:note_on, 0, 60, 100)   # one write per message
```

`getevent` reads the bytes picoruby-midi's input task would read in a build
with both: use one or the other. With an RX pin, `new` also starts the
receive task that keeps the driver's RX buffer from overflowing.
`getevent`'s timestamps are when it read the byte (the ESP32 port keeps no
time per received byte).

### Beside upstream's picoruby-uart-midi

Upstream's `picoruby-uart-midi` (`UART::MIDI`, over `picoruby-uart`) can be
in the same build: the classes differ, and this gem's init functions are
named `mrb_picoruby_uart_midi_driver_gem_*` (`mrbgem.rake` sets the
funcname), since mruby would name both gems' `mrb_picoruby_uart_midi_gem_*`.
With the same name the build still links, but one of the two gems is
silently never initialized. Give the two different UARTs: this one is
`UART_NUM_2` on ESP32 unless built with `-DUART_MIDI_UART_NUM=...`.

Which to use: `UART_MIDI` is the one `picoruby-midi` routes (and
`picoruby-sam2695` sits on); `UART::MIDI` is upstream's, on every port
`picoruby-uart` has (ESP32, RP2040, POSIX). `UART_MIDI` has an ESP32 port
only.

## Notes

- Single-instance for now: one UART_MIDI port per build. Multi-port
  support is a future enhancement.
- The CIN constants (`CIN_NOTE_ON`, `CIN_NOTE_OFF`, ...) match USB-MIDI
  1.0 numeric values so packets can be passed unchanged from
  `picoruby-midi`'s scheduler / clock paths.
- ESP32 port: defaults to `UART_NUM_2`. Override at build time with
  `-DUART_MIDI_UART_NUM=...` if it conflicts with another peripheral.
