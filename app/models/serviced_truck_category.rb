class ServicedTruckCategory < ActiveRecord::Base
  include TagConcern
  configure_tag manage_privileges: :manage_company_tags
  belongs_to            :truck_category
  belongs_to            :service_provider
  has_many              :product_tag_relationships, -> { where({purpose: 'product_tags'})}, :as => :taggable, class_name: 'TagRelationship'
  has_many              :product_tags, source: :tag, through: :product_tag_relationships, class_name: 'Tag'
  has_many              :facility_tag_relationships, -> { where({purpose: 'facility_tags'})}, :as => :taggable,  class_name: 'TagRelationship'
  has_many              :facility_tags, source: :tag, through: :facility_tag_relationships, class_name: 'Tag'
  validates_presence_of :service_provider_id, :truck_category_id
  attr_accessor         :name,                :should_be_saved_in_db

  def name
    truck_category.name if truck_category
  end

  def max_weight
    truck_category.max_weight if truck_category
  end

  def average_kms_per_day
    read_attribute(:average_kms_per_day).presence || truck_category.try(:average_kms_per_day)
  end

  def self.serviced_trucks(sp_id)
    serviced_categories = where(:service_provider_id => sp_id).includes(:truck_category)
    serviced_categories.map { |sc| sc.name }
  end

  def self.seal_number_limit
    [0,1,2]
  end

  [:product_tag_relationships, :facility_tag_relationships].each do |s|
    define_method("create_#{s}") do |current_company, param_ids|
      param_ids = param_ids.presence || []
      shipx_customer_id = current_company.shipx_customer.try(:id)
      to_be_created = []
      to_be_deleted = []
      if param_ids.present?
        ci_tags = Tag.where(id: param_ids, shipx_customer_id: shipx_customer_id)
        ci_tags.each do |tg|
          if self.send(s).where(tag_id: tg.try(:id)).blank?
            to_be_created << tg.try(:id)
          end
        end
      end
      if (self.send(s).map(&:tag_id).map(&:to_s) - param_ids.map(&:to_s)).present?
        to_be_deleted = self.send(s).map(&:tag_id).map(&:to_s) - param_ids.map(&:to_s)
      end
      flag              = true
      TagRelationship.transaction do
        to_be_created.each do |tag_id|
          flag = self.send(s).create(tag_id: tag_id) && flag
        end
        to_be_deleted.each do |tag_id|
          tr = self.send(s).find_by_tag_id(tag_id)
          if tr.present?
            flag = tr.destroy && flag
          end
        end
      end
      flag
    end
  end
end

# == Schema Information
#
# Table name: serviced_truck_categories
#
#  id                  :integer          not null, primary key
#  service_provider_id :integer
#  truck_category_id   :integer
#  created_at          :datetime
#  updated_at          :datetime
#  average_kms_per_day :float
#  seal_number_count   :integer          default(0)
#
# Indexes
#
#  index_serviced_truck_categories_on_service_provider_id  (service_provider_id)
#
