require 'origami'

Origami::ContentStream.class_eval do
	
		def draw_stream(name)
      load! if @instructions.nil?
      @instructions << Origami::PDF::Instruction.new(name)
    end 
end