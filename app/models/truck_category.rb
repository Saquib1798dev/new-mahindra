class TruckCategory < ActiveRecord::Base
  #extend SimpleCache # defined in lib
  #before_save 'self.class.flush_all_cache'
  belongs_to :truck_type
  belongs_to :truck_size
  has_many   :serviced_truck_categories, :dependent => :destroy
  validates_presence_of :truck_type_id, :truck_size_id, :name
  validates_presence_of :max_weight
  before_validation :give_name_if_blank
  before_create :calculate_max_volume_if_blank
  scope :fetch_unsubscribed_truck_categories, ->(company_id) {
                          joins("LEFT OUTER JOIN serviced_truck_categories ON serviced_truck_categories.truck_category_id = truck_categories.id and serviced_truck_categories.service_provider_id = #{company_id}")
                          .where("serviced_truck_categories.service_provider_id is null")}

  def self.list
    @list ||= all.map {|t| [t.name, t.id] }.unshift(['Select', nil])
  end

  def self.all_ids
    @all_ids = self.select(:id).map(&:id)
  end

  def self.set_name_for_all
    all.map { |tc| tc.name = tc.truck_size.name.upcase + " " + tc.truck_type.name.capitalize; tc.save! }
  end

  def seal_number_required?
    truck_type.try(:seal_number_required?)
  end

  def temperature_controlled?
    truck_type.try(:is_temperature_controlled?)
  end

  def volume_limit
    max_volume.to_f > 0 ? max_volume : volume_from_dim
  end

  def self.search(query)
    if query.size > 3
       #query = query.likefy
       where('name like ? ', "%#{query}%").order('created_at DESC')
     else
      []
    end
  end

  private
  def give_name_if_blank
    self.name = truck_size.name.upcase + " " + truck_type.name.capitalize if name.blank?
  end

  def calculate_max_volume_if_blank
    self.max_volume = volume_from_dim if max_volume.blank?
  end

  def volume_from_dim
    max_length.to_f * max_width.to_f * max_height.to_f 
  end
end

# == Schema Information
#
# Table name: truck_categories
#
#  id                   :integer          not null, primary key
#  name                 :string(255)
#  truck_size_id        :integer
#  truck_type_id        :integer
#  max_weight           :decimal(12, 3)
#  pct_weight_tolerance :decimal(12, 3)
#  max_volume           :decimal(12, 3)
#  pct_volume_tolerance :decimal(12, 3)
#  max_length           :decimal(12, 3)
#  max_width            :decimal(12, 3)
#  max_height           :decimal(12, 3)
#  created_at           :datetime
#  updated_at           :datetime
#  average_kms_per_day  :float
#
# Indexes
#
#  index_truck_categories_on_id  (id)
#
