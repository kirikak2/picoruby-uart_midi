# UART_MIDI as a picoruby-midibase transport: getevent / putevent / handle,
# so the UART can be a MIDIBASE::Router source and sink.
#
# Not in mrblib/: a build without picoruby-midibase (MIDoRI, which uses
# picoruby-midi) has no MIDIBASE to include. A build that has it adds this
# file in its build config (mruby only, as picoruby-midibase is):
#
#   conf.gem github: 'kirikak2/picoruby-uart_midi' do |spec|
#     spec.add_dependency 'picoruby-midibase'
#     spec.rbfiles << "#{spec.dir}/mrblib_midibase/uart_midi_midibase.rb"
#   end
#
# It lives beside upstream's picoruby-uart-midi (UART::MIDI, over
# picoruby-uart) in the same build: the two are separate classes on separate
# UARTs. This one is the driver picoruby-midi routes (and SAM2695 sits on);
# give UART::MIDI another unit (on ESP32 this one is UART_NUM_2 unless built
# with -DUART_MIDI_UART_NUM=...).
#
# getevent reads the bytes picoruby-midi's input task would read in a build
# with both: use one or the other.
#
#   din = UART_MIDI.new(17, 18)
#   router = MIDIBASE::Router.new
#   router.connect(:din, synth)
#   Task.new { loop { router.emit(:din, din.getevent) } }
class UART_MIDI
  include ::MIDIBASE

  # As mrblib/'s UART_MIDI.new, plus MIDIBASE's options. With an RX pin the
  # UART's receive task starts too, which keeps the driver's RX buffer from
  # overflowing while nobody reads.
  def initialize(tx_pin, rx_pin, baud = 0, time_signature: [4, 4],
                 max_sysex_bytes: ::MIDIBASE::DEFAULT_MAX_SYSEX_BYTES)
    @tx_pin = tx_pin
    @rx_pin = rx_pin
    @baud   = (baud == 0) ? DEFAULT_BAUD_RATE : baud
    _init(tx_pin, rx_pin, baud)
    _input_start if rx_pin >= 0
    initialize_midibase(time_signature: time_signature, max_sysex_bytes: max_sysex_bytes)
  end

  # One message, written to the UART at once instead of a byte at a time as
  # MIDIBASE#putevent does (one take of the driver's lock, no other sender's
  # bytes in the middle).
  # @return [Integer, false] bytes written, or false (the UART is not up)
  def putevent(command, *values)
    encoded = ::MIDIBASE.encode(command, *values)
    size = encoded.size
    bytes = "\0" * size
    i = 0
    while i < size
      bytes.setbyte(i, encoded[i])
      i += 1
    end
    _write_bytes(bytes) < 0 ? false : size
  end

  private def midi_read_byte
    _read_byte
  end

  # putevent does not come here
  private def midi_write_byte(byte)
    b = "\0"
    b.setbyte(0, byte)
    _write_bytes(b)
  end
end
