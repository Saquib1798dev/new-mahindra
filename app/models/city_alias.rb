class CityAlias < ActiveRecord::Base
  validates_uniqueness_of :alias,scope: :state, :case_sensitive => false,:message => "^Alias already taken for this state"
  validates_presence_of :alias
  validate :check_city

  def check_city
  	city = City.find_by_name_and_state(self.city,state)
  	if city.blank?
  		errors.add(:base,"City should match with master data")
  	end
  end
end

# == Schema Information
#
# Table name: city_aliases
#
#  id         :integer          not null, primary key
#  city       :string(50)
#  alias      :string(50)
#  state      :string(50)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
