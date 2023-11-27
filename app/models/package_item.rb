class PackageItem < ActiveRecord::Base
  belongs_to :lr
  belongs_to :lr_content
  belongs_to :product
  belongs_to :shipper
  belongs_to :service_provider
  belongs_to :provider, :class_name => 'Company'

  attr_accessor :generated_through

  before_validation :set_product, :on => :create, if: Proc.new { |pi| pi.lr_content_id.present? && pi.product_id.blank? }
  before_validation :trim_label_whitespace, if: Proc.new {|pi| pi.label_changed? }
  #validates_uniqueness_of :label, :scope => [:shipper_id]
  validate                  :package_label_uniqueness_validation , :on => :create
  validates_presence_of		:label, :lr_content_id, :lr_id, :product_id # adding new validation please check bulk_generate_package_items in lr model senthil
  after_create :create_general_event, if: Proc.new {|pi| pi.lr.display_package_items.size == pi.lr.number_of_packages }
  after_destroy :general_event_for_deletion, if: Proc.new {|pi| pi.lr.display_package_items.size == 0 } 
  
  def product_name
    lr_content.try(:product_name).presence || product.try(:name)
  end

  def package_label_uniqueness_validation(lables=[])
    reusable_labels = ReusablePackage.reusable_labels_for(lables.presence || label, shipper_id: shipper_id, service_provider_id: service_provider_id)
    if reusable_labels.present?
      reusable_labels.each do |reusable_label|
        active_lrs = reusable_label.active_lrs(self.lr.outsourced?)
        errors.add(:label, "^Label #{self.label} is active for #{active_lrs.map(&:number)}") if active_lrs.present?
      end
    else
      lrs = PackageItem.where(label: lables.presence || self.label, shipper_id: self.shipper_id).map(&:lr).compact.reject(&:canceled?)
      lrs = self.lr.outsourced? ? lrs.select(&:outsourced?) : lrs.reject(&:outsourced?)
      errors.add(:label, "^Package Label should be unique") if lrs.present?
    end
  end

  def self.active_lrs(base_query, label=nil)
    return [] if label.blank?
    lrs = base_query.where("state NOT IN (?)", TransportOrder::CLOSED_STATUSES)
    lrs = lrs.joins(:package_items).where(package_items: {label: label})
    lrs = lrs.preload(provided_service_option: :provided_service)
  end

  def create_general_event
    generated_through_message = generated_through.present? ? "(#{generated_through})" : nil
    attrs = {event_location_facility_id: User.find_by_id(creator_id).try(:facility_id),
             event_location: User.find_by_id(creator_id).try(:facility).try(:full_name),
             description: "All Package Label Generated #{generated_through_message}"
            }
    lr.create_general_event(attrs)
  end

  def general_event_for_deletion
    attrs = {event_location_facility_id: User.find_by_id(creator_id).try(:facility_id),
             event_location: User.find_by_id(creator_id).try(:facility).try(:full_name),
             description: "All Package Label Deleted"
            }
    lr.create_general_event(attrs)
  end

  private

  def set_product
  	self.product_id = lr_content.try(:product_id)
  end

  def trim_label_whitespace
    self.label&.strip!
  end
end

# == Schema Information
#
# Table name: package_items
#
#  id                   :integer          not null, primary key
#  lr_id                :integer
#  lr_content_id        :integer
#  product_id           :integer
#  label                :string(255)
#  shipper_id           :integer
#  service_provider_id  :integer
#  provider_id          :integer
#  is_system_recorded   :boolean          default(FALSE)
#  creator_id           :integer
#  updater_id           :integer
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  is_delivered         :boolean          default(FALSE)
#  is_damaged           :boolean          default(FALSE)
#  master_package_label :string(255)
#
# Indexes
#
#  index_package_items_on_label                    (label)
#  index_package_items_on_lr_id_and_lr_content_id  (lr_id,lr_content_id)
#  index_package_items_on_master_package_label     (master_package_label)
#
