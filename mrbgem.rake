MRuby::Gem::Specification.new('picoruby-uart_midi') do |spec|
  spec.license = 'MIT'
  spec.author  = 'Toshio Maki'
  spec.summary = 'UART/Serial MIDI transport layer for PicoRuby'
  spec.require_name = 'uart_midi'
  spec.add_dependency 'picoruby-machine'
  # The transport registry the UART registers in (midi_transport.h)
  spec.add_dependency 'picoruby-midi_transport', github: 'kirikak2/picoruby-midi_transport'
end
