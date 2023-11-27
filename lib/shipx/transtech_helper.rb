require 'barby'
require 'barby/barcode/code_39'
require 'barby/barcode/code_128'
require 'barby/outputter/png_outputter'
require 'barby/barcode/qr_code'

module TranstechHelper
ChunkyPNG::Color::Black = ChunkyPNG::Color::BLACK if defined?(ChunkyPNG::Color::BLACK) && !defined?(ChunkyPNG::Color::Black)
FILE_NAME_RESTRICTED_CHARS = /[&$+,\/:;=?@<>\[\]\{\}\|\\\^~%# ]/
DOMESTIC_GSTN_FORMAT       = /^(?:^0[1-9]|^[1-2][0-9]|^3[0-7])[A-Z]{5}\d{4}[0-9A-Z]{1}[1-9A-Z]{1}[1-9A-JSZ]{1}[0-9A-Z]{1}$/
INTERNATIONAL_GSTIN_FORMAT = /^(?:^0[1-9]|^[1-2][0-9]|^3[0-7])\d{2}[A-Z]{3}\d{5}(?:NF|UN|ON)[0-9A-Z]{1}$/

  # Normalize a proper noun
  # remove spaces from beginning and end, compact all spaces between words to just one space
  # and capitalize each word
  def normalize_name(name)
    TranstechHelper.normalize_name(name)
  end

  def self.normalize_name(name)
    if name.present?
      name.gsub(/^\s+/, '').gsub(/\s+$/, '').split(/\s+/).map { |w| w.downcase == 'and' ? w.downcase : w.capitalize }.join(' ')
    end
  end

  def self.parse_mobile_number(number)
    return "" if number.blank?
    return Phonelib.parse(number).national(false).to_s.gsub(/^0/, "")
    #.sub!(/\A0+/, '')
  end

  def self.valid_gst_number?(string)
    string.to_s.upcase.match(DOMESTIC_GSTN_FORMAT).present? ||
       string.to_s.upcase.match(INTERNATIONAL_GSTIN_FORMAT).present?
  end

  def self.get_country_code(number)
    return "" if number.blank?
    return Phonelib.parse(number).country
  end

  def self.valid_mobile_number?(number)
    number.present? && Phonelib.valid?(number)
  end

  def self.valid_for_country?(number, country_code)
    return false if number.blank?
    return valid_mobile_number?(number) if number.to_s.starts_with?('+') && country_code.blank?
    Phonelib.valid_for_country?(number, country_code.presence || "IN")
  end

  def self.normalize_phone(number, add_plus=false, country_code = nil)
    return "" if number.blank?
    return "" if country_code.present? && !TranstechHelper.valid_for_country?(number,country_code)
    phone = country_code.present? ? Phonelib.parse(number,country_code) : Phonelib.parse(number)
    phone = phone.e164 if phone.present?
    return "" if phone.blank?
    add_plus.present? ? phone : phone.gsub(/^\+/, '')
  end

  def self.obscure_normalized_phone(normalized_number)
    p = Phonelib.parse(normalized_number)
    "#{p.e164.first(p.country_code.size+3)}#{"x"*(p.e164.size-p.country_code.size-6)}#{p.e164.last(3)} "
  end

  def self.valid_pin_code?(pin,country_code)
    return false if pin.blank? || country_code.blank?
    case country_code.upcase
    when 'IN' then pin.match(/^[1-9]{1}[0-9]{2}\s{0,1}[0-9]{3}$/).present?
    else
      false
    end
  end


#  def self.denormalize_phone(number)
#    TranstechHelper.parse_mobile_number(number)
#  end

  def self.dimension_uom_for_volume(dim_uom)
    case dim_uom
    when 'cms','meters','mms' then 'meters'
    when 'dms' then 'dms'
    else 'feet'
    end
  end

  def self.dimension_uom_for(volume_uom)
    Request::CUBIC_DIM_MAP[volume_uom] if Request::ROAD_VOLUME_MEASURES.include?(volume_uom)
  end

  def self.volume_measure_for(dimensional_uom)
    Request::CUBIC_DIM_MAP.select { |vol_uom, dim_uom| dim_uom == dimensional_uom }.keys.first
  end

  def self.convert_to_cft(volume_in_uom, uom, use_acft=false) 
    self.convert_volume(uom, volume_in_uom, 'feet', use_acft)
  end

  def self.convert_volume(from_dim_measure, from_volume, to_dim_measure, use_acft=false)
    return from_volume.to_f if from_dim_measure == to_dim_measure || from_volume.to_f == 0.0
    from_dim_measure = TranstechHelper.dimension_uom_for(from_dim_measure).presence || from_dim_measure
    to_dim_measure = TranstechHelper.dimension_uom_for(to_dim_measure).presence || to_dim_measure

    #ccm_to_cft_factor = 0.00003531466 # actual metric conversion 1.0 / (30.48 * 30.48 * 30.48) -- 0.00003531466
    ccm_to_cft_factor = use_acft ? 1.0/28316.846592 : 1.0/27000.0 # industry std -- 0.000037037
    ccm_to_cin_factor = 1.0/(2.54*2.54*2.54)
    case [from_dim_measure, to_dim_measure] 
    when ['mms', 'cms'] then from_volume / 1000.0
    when ['mms', 'dms'] then from_volume / 1000000.0
    when ['mms', 'meters'] then from_volume / 1000000000.0
    when ['mms', 'inches'] then from_volume / 1000.0 * ccm_to_cin_factor
    when ['mms', 'feet'] then from_volume / 1000.0 * ccm_to_cft_factor
    when ['cms', 'mms'] then from_volume * 1000.0
    when ['cms', 'dms'] then from_volume / 1000.0
    when ['cms', 'meters'] then from_volume / 1000000.0
    when ['cms', 'inches'] then from_volume * ccm_to_cin_factor
    when ['cms', 'feet'] then from_volume * ccm_to_cft_factor
    when ['dms', 'mms'] then from_volume * 1000000.0
    when ['dms', 'cms'] then from_volume * 1000.0
    when ['dms', 'meters'] then from_volume / 1000.0
    when ['dms', 'inches'] then from_volume * ccm_to_cin_factor * 1000.0
    when ['dms', 'feet'] then from_volume * ccm_to_cft_factor * 1000.0
    when ['meters', 'mms'] then from_volume * 1000000000.0
    when ['meters', 'cms'] then from_volume * 1000000.0
    when ['meters', 'dms'] then from_volume * 1000.0
    when ['meters', 'inches'] then from_volume * ccm_to_cin_factor * 1000000.0
    when ['meters', 'feet'] then from_volume * ccm_to_cft_factor * 1000000.0
    when ['inches', 'mms'] then from_volume / ccm_to_cin_factor * 1000.0
    when ['inches', 'cms'] then from_volume / ccm_to_cin_factor
    when ['inches', 'dms'] then from_volume / ccm_to_cin_factor / 1000.0
    when ['inches', 'meters'] then from_volume / ccm_to_cin_factor / 1000000.0
    when ['inches', 'feet'] then from_volume / 1728
    when ['feet', 'mms'] then from_volume / ccm_to_cft_factor * 1000.0
    when ['feet', 'cms'] then from_volume / ccm_to_cft_factor
    when ['feet', 'dms'] then from_volume / ccm_to_cft_factor / 1000.0
    when ['feet', 'meters'] then from_volume / ccm_to_cft_factor / 1000000.0
    when ['feet', 'inches'] then from_volume * 1728
    else raise ShipxException.new('Unknown volume conversion', self)
    end.round(4)
  end
  def self.convert_dimension(from_dim_measure, from_value, to_dim_measure)
    return from_value.to_f if from_dim_measure == to_dim_measure || from_value.to_f == 0.0
    from_dim_measure = TranstechHelper.dimension_uom_for(from_dim_measure).presence || from_dim_measure
    to_dim_measure = TranstechHelper.dimension_uom_for(to_dim_measure).presence || to_dim_measure

    m_to_in_factor = 39.370
    m_to_feet_factor = m_to_in_factor / 12.0
    case [from_dim_measure, to_dim_measure] 
    when ['mms', 'cms'] then from_value / 10.0
    when ['mms', 'dms'] then from_value / 100.0
    when ['mms', 'meters'] then from_value / 1000.0
    when ['mms', 'inches'] then from_value / 1000.0 * m_to_in_factor
    when ['mms', 'feet'] then from_value / 1000.0 * m_to_feet_factor 
    when ['cms', 'mms'] then from_value * 10.0
    when ['cms', 'dms'] then from_value / 10.0
    when ['cms', 'meters'] then from_value / 100.0
    when ['cms', 'inches'] then from_value /100.0 * m_to_in_factor
    when ['cms', 'feet'] then from_value / 100.0 * m_to_feet_factor
    when ['dms', 'mms'] then from_value * 100.0
    when ['dms', 'cms'] then from_value * 10.0
    when ['dms', 'meters'] then from_value / 10.0
    when ['dms', 'inches'] then from_value / 10.0 * m_to_in_factor
    when ['dms', 'feet'] then from_value / 10.0 * m_to_feet_factor
    when ['meters', 'mms'] then from_value * 1000.0
    when ['meters', 'cms'] then from_value * 100.0
    when ['meters', 'dms'] then from_value * 10.0
    when ['meters', 'inches'] then from_value * m_to_in_factor
    when ['meters', 'feet'] then from_value * m_to_feet_factor
    when ['inches', 'mms'] then from_value / m_to_in_factor * 1000.0
    when ['inches', 'cms'] then from_value / m_to_in_factor * 100.0
    when ['inches', 'dms'] then from_value / m_to_in_factor * 10.0
    when ['inches', 'meters'] then from_value / m_to_in_factor
    when ['inches', 'feet'] then from_value / 12.0
    when ['feet', 'mms'] then from_value / m_to_feet_factor * 1000.0
    when ['feet', 'cms'] then from_value / m_to_feet_factor * 100.0
    when ['feet', 'dms'] then from_value / m_to_feet_factor  * 10.0
    when ['feet', 'meters'] then from_value / m_to_feet_factor
    when ['feet', 'inches'] then from_value * 12.0
    else raise ShipxException.new('Unknown value conversion', self)
    end.round(2)
  end

  def self.convert_weight(from_measure, from_weight, to_measure)
    from_measure = from_measure.capitalize if from_measure.present?
    to_measure = to_measure.capitalize if to_measure.present?
    return from_weight if from_measure == to_measure

    case [from_measure, to_measure]
    when [Request::TONNES, Request::KGS] then from_weight * 1000.0
    when [Request::TONNES, Request::LBS] then from_weight * 2204.62
    when [Request::KGS, Request::TONNES] then from_weight / 1000.0
    when [Request::KGS, Request::LBS] then from_weight * 2.20462
    when [Request::LBS, Request::KGS] then from_weight / 2.20462
    when [Request::LBS, Request::TONNES] then from_weight / 2204.62
    else raise ShipxException.new('Unknown weight conversion', self)
    end.round(3)
  end

  def self.display_month(year, month)
    "#{Date::ABBR_MONTHNAMES[month]}, #{year}" if year && month
  end

  def self.month_list
    (1..12).map { |i| [Date::ABBR_MONTHNAMES[i], i] }
  end

  def self.year_list(next_year=false)
    current_year = Date.current.year
    from_year = current_year - 2
    to_year = next_year ? current_year + 1 : current_year
    (from_year .. to_year).map { |y| [y.to_s, y] }
  end

  def self.get_class(class_name)
    klass = Module.const_get(class_name)
    return klass if klass.is_a?(Class)
  rescue NameError
    return false
  end

  def self.generate_qr_png(text, size=5)
    barcode = Barby::QrCode.new(text, level: :q, size: size)
    barcode.to_png({ xdim: 5 })
  end

  def self.generate_qr_base64(text, size=5)
    Base64.encode64(TranstechHelper.generate_qr_png(text, size))
  end

  def self.generate_barcode(barcode_base_name, number)
    barcode_path = Rails.root.join('public', 'barcodes', barcode_base_name.to_s.gsub(FILE_NAME_RESTRICTED_CHARS, '_') + '.png')
    barcode_symbology = case Rails.application.config.barcode_symbology.to_s.upcase
                        when 'CODE128', 'CODE128A', 'CODE128C' then Barby::Code128A
                        else  Barby::Code39
                        end
    barcode = barcode_symbology.new(number.to_s.upcase)
    File.open(barcode_path, 'w') do |f|
      f.write barcode.to_png(:margin => 3,:xdim =>3 , :height=>40)
    end
  end

  def self.generate_qrcode_from_base64(barcode_base_name, number)
    qrcode_path = Rails.root.join('public', 'barcodes', barcode_base_name.to_s.gsub(FILE_NAME_RESTRICTED_CHARS, '_') + '.png')
    qrcode = Base64.decode64(number.to_s)
    File.open(qrcode_path, 'wb') do |f|
      f.write qrcode
    end
  end

  def self.get_mime_type_for_base64(base64_str)
    #Not exclusive list. We may need to add more
    mime_type_signatures = {
      "iVBORw0KGgo": "image/png",
      "/9j": "image/jpeg",
      "R0lGODdh": "image/gif",
      "R0lGODlh": "image/gif",
      "JVBERi0": "application/pdf"
    }
    mime_type_signatures.each do |sig, mime_type|
      if base64_str.starts_with?(sig.to_s)
        return mime_type
      end
    end
    nil
  end

  def self.data_uri(base64_str)
    return unless base64_str.present?
    get_mime_type_for_base64(base64_str).present? ? "data:#{get_mime_type_for_base64(base64_str)};base64,#{base64_str}" : ""
  end
  
  def self.barcode_url(barcode_base_name)
    File.join('/', 'barcodes', barcode_base_name.to_s.gsub(FILE_NAME_RESTRICTED_CHARS, '_') + '.png');
  end

  def self.notify_date(date)
    date.present? && date.try(:strftime, '%d-%b-%Y %I:%M %p') || ""
  end

  def self.notify_date_without_time(date)
    date.present? && date.try(:strftime, '%d-%b-%Y') || ""
  end

  def self.notify_date_only_time(date)
    date.present? && date.try(:strftime, '%I:%M %p') || ""
  end
  def self.notify_date_24hr_Clock(date)
    date.present? && date.try(:strftime, '%d/%m/%Y %H:%M') || ""
  end

  def self.notify_price(price)
    price.to_f.round(2)
  end

  def self.float_value(value)
    Float(value) rescue nil
  end

  def self.int_value(value)
    self.float_value(value).try(:to_i)
  end

  def self.is_html?(string)
    string.present? && string.match(/^\s*<[^Hh>]*html/).present?
  end

  def self.sqlify(array)
    return array if array.blank?
    array.size == 1 ? array.first : array
  end

  def self.log_memory(str)
    memory_usage = `ps -o rss= -p #{Process.pid}`.strip
    Rails.logger.info "############# memory usage -- #{str} -- [(RAM(RSS): #{memory_usage}) -- #{Time.current}"
  end

  def self.valid_pin?(pin, state=nil, override=false)
    return false unless pin.present?
    return true unless Rails.application.config.validate_pincode.present? || override
    query = PinCode.where(code: pin)
    query = query.where(state: state) if state.present?
    query.exists?
  end

  def self.convert_to_xml(data, throw_exception=false)
    return nil unless data.present?
    xml = nil
    begin
      xml = data.is_a?(Nokogiri::XML::Document) ? data : Nokogiri::XML(data.to_s)
    rescue Exception => e
      Rails.logger.error "Unable to convert to xml:"
      Rails.logger.error "input #{data.to_s}"
      Rails.logger.error "Exception #{e.inspect}"
      raise e if throw_exception
    end
    xml
  end

  def self.sanitize_xlsx_str(str)
    ##xls puts .0 if numeric value
    str.present? && str.is_a?(String) ? str.strip.gsub(/\.0$/, "") : str
  end

  def self.sanitize_str(str)
    str.present? && str.is_a?(String) ? str.strip : str
  end

  def self.get_weight_uom(in_value)
    Request::ROAD_WEIGHT_MEASURES.detect { |wm| wm.downcase == in_value.try(:downcase) }
  end

  def self.sanitize_mobile_no(m_no)
    m_no.strip.is_a?(String) && (m_no.length > 10) ? m_no : "91" + m_no
  end

  def self.to_xls(rows=[], options={})
    highlighted = options.delete(:highlighted)
    _headers = options[:headers]
    return rows.to_xls(options) unless highlighted.present? && _headers.present?

    book = ToXls::Writer.new(rows.to_a, options).write_book(Spreadsheet::Workbook.new)
    sheet1 = book.worksheet(0)
    highlight_format = Spreadsheet::Format.new(pattern: 1, pattern_fg_color: :yellow)
    highlighted.each do |hc|
      index = _headers.index(hc)
      next if index.blank?
      sheet1.each(1) { |row| row.set_format(index, highlight_format) }
    end
    StringIO.new.tap { |io| book.write(io) }.string
  end

  def self.convert_xml_to_json(xml=nil)
    return {} unless xml.present?
    #Hash.from_xml(xml.gsub(/<(\/)?([0-9]+)(\/)?>/, '<\1_\2\3>')).to_json
    Hash.from_xml(xml).to_json
  end

  def self.email_sender_id(obj)
    shipx_customer = obj.shipx_customer if obj.respond_to?(:shipx_customer)
    shipx_customer.present? && shipx_customer.email_notification_sender_id.presence || ShipxConfig::DEFAULT_EMAIL_SENDER_ID
  end

  def self.email_prefix(obj)
    shipx_customer = obj.shipx_customer if obj.respond_to?(:shipx_customer)
    "[#{(shipx_customer && shipx_customer.short_code.presence) || "shipX.in"}]"
  end

  def self.default_host(obj)
    shipx_customer = obj.shipx_customer if obj.respond_to?(:shipx_customer)
    (shipx_customer && shipx_customer.host_url.presence) || URI(ShipxConfig::CURRENT_HOST_NAME).host
  end

  def self.resize_img(data, extn='jpg')
    return data if !['jpg', 'jpeg', 'tif'].include?(extn) || data.size/1024.0/1024.0 < 2.75

    original_data = Magick::ImageList.new.from_blob(data)
    if extn == "tif" && original_data.size > 1
      original_data = original_data.first
      data = original_data.to_blob
    end

    file_size_in_mb = data.size/1024.0/1024.0
    return data if file_size_in_mb < 2.75

    scaled_image = if file_size_in_mb > 2.75 && file_size_in_mb <= 5.0
                      original_data.scale(0.7)
                   elsif file_size_in_mb > 5.0 && file_size_in_mb < 7.0
                      original_data.scale(0.6)
                   else
                      original_data.scale(0.25)
                   end
    scaled_image.to_blob
  end

  def self.generate_company_code(code_ranges)
    NumericRange.next(code_ranges)
  end

  def self.valid_code_ranges(type,current_company_id,purpose)
    return if type.nil? || current_company_id.nil?
    current_company = Company.find(current_company_id)
    code_ranges =  type == "Shipper" ? current_company.try(:customer_code_ranges).where(is_disabled: false).send("for_#{purpose}").sort_by{|r| r.priority.to_i } :
                                       current_company.try(:vendor_code_ranges).where(is_disabled: false).send("for_#{purpose}").sort_by{|r| r.priority.to_i } 
    code_ranges
  end

  def self.currency_code(country_code)
    if country_code.blank? || country_code == "IN"
      'Rs.'
    else
      countries = Rails.application.config.country_currency_codes.countries || {}
      countries[country_code].try(:[], 'currency_code').to_s
    end
  end

  def self.country_name(country_code)
    return if country_code.blank?
    countries = Rails.application.config.country_currency_codes.countries || {}
    countries[country_code].try(:[], 'country_name').to_s
  end

  def self.currency_subunit(country_code)
    countries = Rails.application.config.country_currency_codes.countries || {}
    countries[country_code].try(:[], 'subunit').to_s
  end

  def self.operational_parameter_for(company_id, parameter)
    (Rails.application.config.operational.send(company_id.to_s).presence || {})[parameter].presence || Rails.application.config.operational.send(parameter)
  end

end
