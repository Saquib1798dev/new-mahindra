require 'memoist'
class Product < ActiveRecord::Base
  extend Memoist
  # extend ActiveSupport::Memoizable
  FIFO_PERIOD_DAILY = 'daily'
  FIFO_PERIOD_WEEKLY = 'weekly'
  FIFO_PERIOD_MONTHLY = 'monthly'

  FIFO_PERIOD_OPTIONS = [FIFO_PERIOD_DAILY, FIFO_PERIOD_WEEKLY, FIFO_PERIOD_MONTHLY]

  audited  except: [:updater_id], allow_mass_assignment: true

  belongs_to                :shipper,             :class_name => 'Company'
  belongs_to                :product_category,    :class_name => 'CategoryCode'
  belongs_to                :allowable_excursion
  belongs_to                :storage_category,    :class_name => 'CategoryCode'
  has_many                  :product_services,    :class_name => 'ServiceProduct', dependent: :destroy
  validates_presence_of     :name,                :shipper_id
  validates_inclusion_of    :unit_type,:in => proc { |cc| ConsignmentContent.road_unit_types(cc.current_user.try(:shipx_customer) ) }  ,:if => Proc.new { |cc1| cc1.unit_type_changed?}
  validates_inclusion_of    :uom,                 :in => ConsignmentContent::ROAD_DIMENSIONAL_UOM_TYPES, :allow_blank => true
  validates_numericality_of :length,              :greater_than => 0, :allow_blank => true
  validates_numericality_of :width,               :greater_than => 0, :allow_blank => true
  validates_numericality_of :height,              :greater_than => 0, :allow_blank => true
  validates_numericality_of :unit_weight,         :greater_than_or_equal_to => 0, :allow_blank => true
  validates_inclusion_of    :unit_weight_measure, :in => Request::ROAD_WEIGHT_MEASURES, :allow_blank => true

  validate                  :has_a_valid_product_category
  validate                  :check_for_unit_type
  validate                  :has_valid_storage_category
  validates_inclusion_of    :fifo_period, in: FIFO_PERIOD_OPTIONS, allow_blank: true
  validates_numericality_of :master_pack_quantity,:greater_than_or_equal_to => 1, :allow_blank => true

  before_save               :set_display_name
  before_destroy            :can_delete?
  validates_uniqueness_of   :name, :scope => [:shipper_id], :case_sensitive => false

  # acts_as_xapian :texts =>  [:name, :shipper_name, :display_name, :allowable_excursion_code],
  #                :terms =>  [[:shipper_id_to_s, "A", "company"]]
  scope :check_item_exists, ->(name,shipper_id) {where(name:name,shipper_id:shipper_id)}
  def self.get_product(id, shipper_id, name)
    if id.present?
      find_by_id(id) 
    elsif name.present?
      find_by_shipper_id_and_name(shipper_id, name) 
    end
  end

  def allowable_excursion_code
    allowable_excursion.try(:code)
  end

  def allowable_excursion_disply_name
    allowable_excursion.try(:display_name)
  end

  def min_temperature
    allowable_excursion.try(:min_temperature)
  end

  def max_temperature
    allowable_excursion.try(:max_temperature)
  end

  def self.get_product_wrt_consignor_consignee(id, shipper_id, name, consignor_c_id, consignee_c_id)
    product = nil
    if id.present?
      product = find_by_id(id)
    else
      product = find_by_shipper_id_and_name(consignor_c_id, name) if consignor_c_id.present? && name.present?
      product = find_by_shipper_id_and_name(consignee_c_id, name) if !product.present? && name.present? && consignee_c_id.present? 
      product = find_by_shipper_id_and_name(shipper_id, name) if !product.present? && name.present? && shipper_id.present?
    end  
    product
  end

  def current_user
    return unless ConsignmentContent.respond_to?(:stamper_class) && ConsignmentContent.stamper_class.respond_to?(:stamper)
    User.find_by_id(ConsignmentContent.stamper_class.stamper) if ConsignmentContent.stamper_class.stamper.present?
  end

  def shipx_customer
    @shipx_customer ||= self.shipper.try(:shipx_customer)
  end

  def shipper_id_to_s
    shipper_id.to_s
  end

  def shipper_name
    return @shipper_name if @shipper_name
    @shipper_name = shipper.try(:name).to_s
  end

  def self.find_products_like(companies, str)
    _companies = (companies || []).select(&:has_catalog?)
    return [] if str.length < 3 || _companies.blank?
    where(:active => true, :shipper_id => _companies.map(&:id)).where("display_name LIKE ?", "%#{str}%").limit(5)
    #query = "(" +  _companies.map { |c| "company:#{c.id}" }.join(" OR ") + ") " + str.xapianize
    #search = ActsAsXapian::Search.new([Product], query, :limit => 5)
    #search.results.map { |r| r[:model] }
  end

  def self.find_product(companies, str)
    _companies = (companies || []).select(&:has_catalog?)
    return nil if str.blank? || _companies.blank?
    products = where(:active => true, :shipper_id => _companies.map(&:id)).where("display_name LIKE ?", "%#{str}%")
    products = products.select { |c| c.name.to_s.downcase == str.to_s.downcase } if products.size > 1
    products.size == 1 ?  products.first : nil
  end

  def self.catalog_exists_for?(company_id)
    return COMPANY_CATALOG_MAP[company_id] unless COMPANY_CATALOG_MAP[company_id].nil?
    COMPANY_CATALOG_MAP[company_id] = where(:shipper_id => company_id).first.present?
  end

  def show_name(c_id=nil)
    (c_id == shipper_id) ? display_name : "#{display_name} (#{shipper_name})" 
  end
  
  def allow_float_quantity?
    ConsignmentContent.allow_float_quantity?(unit_type,shipx_customer)
  end

  def deactivate!
    if can_delete?
      self.active = false
      save!
    end
  end
  
  def inactive?
    !active?
  end

  def product_category_name
    return @product_category_name if @product_category_name.present?
    return nil if product_category.blank?
    @product_category_name = product_category.try(:name)
  end

  def autocomplete_data(c_id)
    { id: id, label: show_name(c_id), value: display_name, unit_type: unit_type,
      length: length, height: height, width: width, uom: uom,
      unit_weight: unit_weight, unit_weight_measure: unit_weight_measure, product_category_name: product_category_name, uom_overridden: uom_can_be_overridden }
  end

  def temperature_controlled?
    allowable_excursion.present?
  end

  def unit_weight_per_cft
    weight_per_cft if weight_per_cft.present?
  end

  memoize :allow_float_quantity?

  private

  def check_for_unit_type
    if new_record?
      errors.add(:unit_type, "^Unit type mube be selected") unless unit_type.present?
    elsif self.changes.present? && self.changes.key?("unit_type")
      errors.add(:unit_type, "^Unit type cannot be changed")
    end
  end

  def has_a_valid_product_category
    if product_category_id.present? && (product_category.blank? || product_category.category != PRODUCT)
      errors.add(:base, "Not a valid product category")
    end
  end

  def has_valid_storage_category
    errors.add(:storage_category_id, "^Invalid storage category") if storage_category_id.present? && (storage_category.blank? || storage_category.category != STORAGE_CODE)
  end

  def set_display_name
    self.display_name = [name, description].map(&:presence).compact.join(": ")
  end

  def can_delete?
    check_for_inventory
    #errors.add(:base, "#{name} has inventory, cannot be deleted") if has_inventory?
    errors.add(:base, "#{name} has active requests, cannot be deactivated") if 
        ConsignmentContent.find_all_by_product_id(id).select{|x| Request::DASHBOARD_STATUSES.include?(x.request.try(:status))}.present?
    errors.add(:base, "#{name} has active consignments, cannot be deactivated") if 
      LrContent.find_all_by_product_id(id).select{|x| Lr::DASHBOARD_STATUSES_WITHOUT_DISPATCHED.include?(x.lr.try(:state))}.present?
    errors.blank?
  end

  def has_inventory?
    id && Inventory.find_by_manufacturer_id_and_product_id(shipper_id, id).present?
  end

  def check_for_inventory
    inventory_list = Inventory.find_all_by_product_id(id)
    if inventory_list.select { |i| i.quantity != 0 }.present?
      errors.add(:base, "Product #{name} has inventory")
    else
      inventory_list.map(&:destroy)
    end
    errors.blank?
  end

  def self.search(query)
    where('name like ? or description like ?', "%#{query}%", "%#{query}%")
  end
end

# == Schema Information
#
# Table name: products
#
#  id                     :integer          not null, primary key
#  shipper_id             :integer
#  name                   :string(255)
#  uom                    :string(255)
#  length                 :string(255)
#  width                  :string(255)
#  height                 :string(255)
#  unit_type              :string(255)
#  unit_weight            :decimal(12, 3)
#  unit_weight_measure    :string(10)
#  notes                  :text
#  product_category_id    :integer
#  description            :string(255)
#  display_name           :string(510)
#  active                 :boolean          default(TRUE), not null
#  allowable_excursion_id :integer
#  storage_category_id    :integer
#  fifo_period            :string(64)
#  master_pack_quantity   :integer
#  uom_can_be_overridden  :boolean          default(FALSE)
#  is_default             :boolean
#  weight_per_cft         :decimal(12, 3)
#
# Indexes
#
#  index_products_on_shipper_id           (shipper_id)
#  index_products_on_shipper_id_and_name  (shipper_id,name) UNIQUE
#
