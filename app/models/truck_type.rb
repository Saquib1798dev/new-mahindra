class TruckType < ActiveRecord::Base
  #extend SimpleCache # defined in lib
  #before_save 'self.class.flush_all_cache'
  validates_presence_of :name
  has_many :truck_categories, :dependent => :destroy

  def self.name_and_id_list
    @name_and_id_list ||= all.collect { |t| [t.name, t.id] }
  end

  def self.all_types
    @all_types ||= all.collect { |t| t.name }
  end

  def seal_number_required?
    #true if name == 'CLOSED' # hack
    name.try(:upcase) == 'CLOSED' ? true : false
  end

  def self.all_ids
    @all_ids = self.select(:id).map(&:id)
  end
end

# == Schema Information
#
# Table name: truck_types
#
#  id                        :integer          not null, primary key
#  name                      :string(255)
#  created_at                :datetime
#  updated_at                :datetime
#  is_temperature_controlled :boolean
#
