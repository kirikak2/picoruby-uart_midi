MRuby::Gem::Specification.new('picoruby-uart_midi') do |spec|
  spec.license = 'MIT'
  spec.author  = 'Toshio Maki'
  spec.summary = 'UART/Serial MIDI transport layer for PicoRuby'
  spec.require_name = 'uart_midi'
  spec.add_dependency 'picoruby-machine'
  # mruby names a gem's init functions after the gem's name with '-' as '_':
  # picoruby-uart_midi and upstream's picoruby-uart-midi (UART::MIDI) would
  # both be mrb_picoruby_uart_midi_gem_init, and a build with both would not
  # link. This one takes another name (src/mruby/uart_midi.c).
  def spec.funcname
    'picoruby_uart_midi_driver'
  end
  # The transport registry the UART registers in (midi_transport.h)
  spec.add_dependency 'picoruby-midi_transport', github: 'kirikak2/picoruby-midi_transport'
end
