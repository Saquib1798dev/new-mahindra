class IndividualRecordError < StandardError; end;

def outfilename(infilename)
  basename = File.basename(infilename)
  outdir = Rails.root.to_s + '/public/file_upload_error/'
  ext = File.extname(basename).presence
  outdir + (ext ? basename.split(".")[0..-2].join('.') : basename) + '_error' + ext.to_s
end

def get_data(line, delim, fields)
  clone_line = line.to_s.clone.encode('UTF-16le', invalid: :replace, replace: '').encode('UTF-8')
  return nil if clone_line.blank? || clone_line.sanitize!.blank?

  in_array = clone_line.split(delim)
  Hash.new.tap do |hash|
    fields.each_with_index do |field, index|
      hash[field] = in_array[index].try(:sanitize!)
    end
  end
end

def get_matching_data(data, array)
  data.presence && array.presence && array.detect { |elem| elem.match(Regexp.new(data, true)).presence || elem.match(Regexp.new(Regexp.escape(data), true)).presence }
end

def process_file_live(live_run=false)
  if live_run
    yield
  else
    Shipper.transaction do
      yield
      raise ShipxException.new("Rolling back changes -- not live_run", self)
    end
  end
end

def process_file(filename, fields, delim="|", live_run=false)
  process_file_live(live_run) do
    File.open(outfilename(filename), "w") do |output|
      File.open(filename, "r") do |file|
        output.puts(file.gets.chomp + delim + '"Error"') # first line is format
        while line = file.gets.try(:chomp)
          data = get_data(line, delim, fields)
          next if data.blank?
          begin
            Shipper.transaction(requires_new: true) do 
              yield data
            end
          rescue IndividualRecordError => e
            output.puts(line + DELIM + "\"#{e.try(:message)}\"")
            puts "Rolling back changes for #{line[0..50]} -- #{e.try(:message)}" #consume exception
            output.flush
            #puts e.backtrace
          end
        end
      end
    end
  end
end

def difftime(t2, t1)
  (t1.blank? || t2.blank?) && 0.0 || (t2 - t1).to_f.round(2)
end

def is_value_true_or_false?(data_col)
  ["true", "yes", "y"].include?(data_col.try(:downcase)) ? true : ["false", "no", "n", nil].include?(data_col.try(:downcase)) ? false : data_col
end

