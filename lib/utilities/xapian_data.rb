def generate_table_for_terms_and_text
  whole_str = ""
  Dir.foreach("#{Rails.root.to_s}/app/models") do |model_path| 
    klass = model_path.gsub(/\..*$/,'').classify.constantize
    next unless klass.ancestors.include?(ActiveRecord::Base) && klass.respond_to?(:xapian_options)
    str = ""
    str += "<tr>"
    str += "<td>#{klass.to_s}</td>"
    str += "<td>"
    str += (klass.xapian_options[:terms] || []).map { |term| "#{term.last} => #{term.first}" }.join("<br\/>")
    str += "</td>"
    str += "<td>"
    str += (klass.xapian_options[:texts] || []).map { |text| text }.join("<br\/>")
    str += "</td>"
    str += "</tr>"
    whole_str << str << "\n"
  end
  whole_str
end
def get_term_list
  term_list = []
  Dir.foreach("#{Rails.root.to_s}/app/models") do |model_path| 
    klass = model_path.gsub(/\..*$/,'').classify.constantize
    next unless klass.ancestors.include?(ActiveRecord::Base) && klass.respond_to?(:xapian_options)
    (klass.xapian_options[:terms] || []).map{ |term| term_list << [term[1], term.last] }
  end
  term_list
end
#File.open('/tmp/1', 'w') { |f| f.puts(generate_table_for_terms_and_text) }
get_term_list.uniq.sort_by(&:first).each {|x| puts "<tr><td>#{x.first}</td><td>#{x.last}</td></tr>" }
