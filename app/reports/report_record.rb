require 'rubygems'
require 'zip'
class ReportRecord < Struct
  include Comparable

  def self.to_csv(records, criterias=nil, selected_columns=nil)
    return "" unless (records && records.length > 0) || selected_columns.present?
    keys = records.first.try(:keys) || selected_columns
    header_criterias = criterias.present? ? criterias : []
    CSV.generate do |csv|
      csv << keys.map { |k| human_attribute_name(k) } + header_criterias
      records.each do |r|
        csv << keys.map { |k| r.send(k) }
      end
    end
  end

  def attributes
    self # hack for making to_csv work
  end

  alias :keys :members

  def self.human_attribute_name(column_name)
    column_name.to_s.titleize if column_name.present?
  end

  def self.sorter_array=(sorter_array)
    @sorter_array = sorter_array
  end

  def self.sorter_array 
    @sorter_array 
  end

  def <=>(anotherRecord)
    return 0 if self.class.sorter_array.blank?

    sort_value = 0
    self.class.sorter_array.each do |sorter|
      column_name = sorter.column_name

      if column_name.present? and respond_to?(column_name) and anotherRecord.respond_to?(column_name)
        op = (sorter.order == :desc) ? -1 : 1
        type = sorter.type
        sort_value = op * (format((send column_name), type) <=> format((anotherRecord.send column_name), type))
        break if sort_value != 0 
      end
    end

    return sort_value
  end

  def format(value, type)
    case type
      when :string then value.to_s
      when :number then value.to_f
      when :datetime, :date then (value.present?) ? value.to_time : LOW_DATE
      when :time then (value.present?) ? Time.zone.parse(value) : Time.zone.parse("00:00:00")
      else value.to_s
    end
  end

  def self.zip_report(file_name, report_format, record_array)
    temp_file = Tempfile.new(file_name.gsub('/', '') + ".zip")
    Zip::File.open(temp_file.path, Zip::File::CREATE) do |zipfile|      
      report_format == XLS_FORMAT ? zipfile.get_output_stream(file_name + ".xls") { |os| os.write(record_array) } :
        zipfile.get_output_stream(file_name + ".csv") { |os| os.write(record_array) }
    end
    return File.read(temp_file.path)
  end

end

class Sorter
  attr_accessor :column_name, :order, :type
end

def get_time(datetime)
  if datetime.present?
    datetime.strftime('%I:%M %p')
  end
end

def get_date_for_criteria(datetime)
  if datetime.present?
    datetime.strftime('%d-%b-%Y')
    #datetime.to_date
  end
end

def y_or_n(boolean)
  ["y", "true"].include?(boolean.to_s.downcase) ? "Y" : "N"
end

def yes_or_no(boolean)
  ["y", "true"].include?(boolean.to_s.downcase) ? "Yes" : "No"
end

def get_date(datetime)
  if datetime.present?
    report_format == HTML_FORMAT ? datetime.strftime('%d-%b-%Y') : datetime.to_date
  end
end

def get_datetime(datetime)
  if datetime.present?
      datetime.strftime('%d-%b-%Y %I:%M %p')
   # datetime.strftime('%b %d, %Y %I:%M %p')
  end
end

def number_to_currency(number)
  return 0.00 if number.to_f.zero?
  string = number.to_f.round(2).to_s.split('.')
  number = string[0].reverse.gsub(/(\d{3})/,'\1,').reverse
  number = number.gsub(/^,/, '') + '.' + string[1] if string[1] # remove leading comma
  number = number[1..-1] if number[0] == 44
  number
end

def percentage_for(total, value)
  return "0.0 %" unless total.to_f > 0.00 && value.to_f > 0.00
  "#{((value / total) * 100).to_f.round(2)} %"
end

def humanize_seconds(seconds)
  [[60, :seconds], [60, :minutes], [24, :hours], [1000, :days]].map{ |count, name|
    if seconds > 0
      seconds, n = seconds.divmod(count)
      if n.to_i != 0
        if n.to_i == 1
          "#{n.to_i} #{name.to_s.singularize}"
        else
          "#{n.to_i} #{name}"
        end
      end
    end
  }.compact.reverse.join(' ')
end

def find_other_charge_by(total, remaining)
  return 0.00 unless total.present? && remaining.present?
  total = total.gsub(',','').to_f if total.is_a?(String)
  remaining = [remaining] if !remaining.is_a?(Array)
  (total - remaining.compact.map{|a| a.is_a?(String) ? a.gsub(',','').to_f : a.to_f}.sum).to_f.round(2)
end

def build_sorter_array
  sorter_array = []
  (1..3).each do |i|
    sorter = Sorter.new
    sorter.column_name = send "sort_#{i}_column"
    if sorter.column_name.present?
      sorter.order = (send "sort_#{i}_order") == "desc" ? :desc : :asc
      sorter.type = (respond_to?('sort_type')) ? sort_type(sorter.column_name) : :string #implement sort_type in specific report. see delivery_report
      sorter_array << sorter
    end
  end
  sorter_array
end

def sort_report(record_array)
  record_array.first.class.sorter_array = build_sorter_array
  record_array.sort! if record_array.first.class.sorter_array.present?
end

def get_date_range(date_range_type, start_date, end_date)
  today = Time.zone.today

  case date_range_type
    when 'date_range'
      start_date = Time.zone.parse(start_date).to_date
      end_date = Time.zone.parse(end_date).to_date
    when 'yesterday'
      start_date = today - 1
      end_date = start_date
    when 'today'
      start_date = today 
      end_date = start_date
    when 'tomorrow'
      start_date = today + 1
      end_date = start_date
    when 'last_week'
      start_date = today - today.cwday - 6 # to start the week on sunday replace today.cwday with (today.wday -1) for this value it will be  today - today.wday - 7
      end_date = today - today.cwday # to start the week on sunday today - today.wday - 1
    when 'this_week'
      start_date = today - today.cwday + 1
      end_date = today - today.cwday + 7
    when 'next_week'
      start_date = today - today.cwday + 8
      end_date = today - today.cwday + 14
    when 'last_month'
      start_date = (today.month > 1) ? Date.new(today.year, today.month - 1, 1) : Date.new(today.year - 1, 12, 1)
      end_date = (today.month > 1) ? Date.new(today.year, today.month - 1, -1) : Date.new(today.year - 1, 12, -1)
    when 'this_month'
      start_date =  Date.new(today.year, today.month, 1) 
      end_date =  Date.new(today.year, today.month, -1) 
    when 'next_month'
      start_date = (today.month < 12) ? Date.new(today.year, today.month + 1, 1) : Date.new(today.year + 1, 1, 1)
      end_date = (today.month < 12) ? Date.new(today.year, today.month + 1, -1) : Date.new(today.year + 1, 1, -1)
    when 'last_30_days'
      start_date = today - 30
      end_date = today
    else # default is thsi week
      start_date = today - today.cwday + 1
      end_date = today - today.cwday + 7
  end

  return start_date, end_date
end

def add_report_obj_for_selected_col_to_record_array(record_array, record_obj, sel_record_class, selected_columns)
  sel_record_obj = sel_record_class.new(*selected_columns.map { |k| '' })
  sel_record_obj.keys.each { |k|
    sel_record_obj[k] = record_obj[k] if record_obj.respond_to?(k)
  }
  record_array.push sel_record_obj
end

def constant_find_by(model, value)
  model.constants.find{ |name| model.const_get(name) == value }
end

def find_preload_of(selected_columns)
  return nil if selected_columns.blank?
  preload = selected_columns.map{|k, v| v[:preload]}.compact.uniq.flatten
  preload.present? ? preload : nil
end

def insert_try_to(model, loop_char, value)
  return " " unless loop_char.is_a?(String) && value.present? && model.present?
  if model.is_a?(AttachedVehicleOrder)
    string = value[:attached_vehicle_order] || value[:default]
  elsif model.is_a?(TripOrder)
    string = value[:trip_order] || value[:default]
  else
    string = value[:default]
  end

  str = string.gsub("(", ", ").gsub(")", "").gsub(".", ").try(:")
  str.insert(0, "#{loop_char}.try(:").insert(-1, ")")
end
