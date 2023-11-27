class Otp < ActiveRecord::Base

  DEFAULT_TAG="default"

  belongs_to :otpable,  polymorphic: true

  def self.manage_otp(otpable, mobile_no, remote_ip_address=nil, template_type='otp_template', otp_size=nil, tag=DEFAULT_TAG, otp_expiry_time=30.minutes)
    mobile_no = otpable&.mobile_number if !mobile_no.present? && otpable.present? && otpable.respond_to?(:mobile_number)
    mobile_no = TranstechHelper.normalize_phone(mobile_no, false)
    raise "Mobile Number not available" if mobile_no.blank?
    otp = get_otp(mobile_no, otpable, tag)
    otp ||= Otp.create_otp(mobile_no, otpable, remote_ip_address, otp_size, tag, otp_expiry_time)
    otp.send_otp(template_type)
    otp
  end

  def self.create_otp(mobile_number, otpable, remote_ip_address, otp_size, tag, otp_expiry_time)
    otp_val = generate_unique_otp(otp_size)
    otp = create_otp_in_cache(mobile_number, otpable, otp_val, remote_ip_address,  otp_expiry_time, tag) if ShipxCache.trusted_cache_store?
    #cache response if false, possibly memcache is down. So, persist in db
    otp = create_otp_in_db(mobile_number, otpable, otp_val, remote_ip_address, otp_expiry_time, tag) unless otp.present?
    otp
  end

  def self.create_otp_in_cache(mobile_number, otpable, otp_val, remote_ip_address,  otp_expiry_time, tag)
    # returning otp instance, so that we can use exising methods for sending sms etc.
    otp = Otp.new( mobile_number: mobile_number, otpable: otpable, otp: otp_val, remote_ip_address: remote_ip_address, otp_expiry_at: Time.now + otp_expiry_time)
    Otp.cache_write(otp_expiry_time, 'create_otp_in_cache', nil, otp_val, mobile_number, otpable_type(otpable), otpable_id(otpable), tag) ? otp : nil
  end

  def self.create_otp_in_db(mobile_number, otpable, otp_val, remote_ip_address,  otp_expiry_time, tag)
    Otp.create!(mobile_number: mobile_number, otpable: otpable, otp: otp_val, remote_ip_address: remote_ip_address, otp_expiry_at: Time.now + otp_expiry_time, tag:tag)
  end

  def self.otpable_type(otpable)
    return  unless otpable.present?
    otpable.class.base_class.class_name
  end

  def self.otpable_id(otpable)
    return unless otpable.present?
    otpable.id if otpable.respond_to?(:id)
  end

  def self.get_otp(mobile_number, otpable, tag)
    mobile_number = TranstechHelper.normalize_phone(mobile_number, false)
    otp_val = Otp.cache_read('create_otp_in_cache', nil, mobile_number, otpable_type(otpable), otpable_id(otpable), tag) if  ShipxCache.trusted_cache_store?
    if otp_val.present?
      otp = Otp.new(mobile_number: mobile_number, otpable: otpable, otp:otp_val, tag: tag)
    else
      otp = Otp.where(mobile_number: mobile_number, otpable_id: otpable_id(otpable), otpable_type: otpable_type(otpable), tag: tag).where('otp_expiry_at > ?', Time.now).try(:first)
    end
    otp
  end

  def self.generate_unique_otp(otp_size=4)
    otp_size = 4 if otp_size.nil?
    ([*('0'..'9')]*2).shuffle[0,otp_size].join
  end

  def send_otp(template_type='otp_template')
    message, content_id = sms_content_with_id(template_type)
    self.send_sms(message, mobile_number, false, nil, nil, content_id)
  end

  def send_sms(message, mobile_no, mail_on_fail=false, sender_id=nil, company_id=nil, content_id=nil)
    SMSNotifier.deliver_sms(message, mobile_no, mail_on_fail, sender_id, company_id, content_id)
  end

  def self.verify_otp_input(mobile_no, otpable, otp_value, tag=DEFAULT_TAG)
    otp = get_otp(mobile_no, otpable, tag)
    # Earlier this method will respond with otp. Doesn't make much sense. Checked all existing code will work with true also.
    otp&.otp == otp_value
  end

  def sms_xml
    procs = Proc.new do |op, rec|
      op[:builder].tag!('otp', rec.otp)
      op[:builder].tag!('otp-expiry', TranstechHelper.notify_date(rec.otp_expiry_at))
      otpable.otp_sms_attributes(tag).map{|k,v| op[:builder].tag!(k.to_s.dasherize, v)} if otpable.respond_to?(:otp_sms_attributes)
    end

    methods = [:mobile_number]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'otp')
  end

  def sms_content(template_base_name)
    company_ids = [1]
    template = TemplateHelper.template(SMS, template_base_name, company_ids)
    ShipX::Xslt.new(template).apply_to(self.sms_xml) if template.present?
  end

  def sms_content_with_id(template_base_name)
    company_ids = [1]
    template, content_id = TemplateHelper.sms_template_with_content_id(template_base_name, company_ids)
    [ShipX::Xslt.new(template).apply_to(self.sms_xml), content_id] if template.present?
  end
end

# == Schema Information
#
# Table name: otps
#
#  id                :integer          not null, primary key
#  mobile_number     :string(255)
#  otpable_type      :string(255)
#  otpable_id        :integer
#  remote_ip_address :string(255)
#  otp               :string(255)
#  otp_expiry_at     :datetime
#  created_at        :datetime
#  updated_at        :datetime
#  tag               :string(255)
#
