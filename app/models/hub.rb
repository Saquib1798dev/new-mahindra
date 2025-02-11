class Hub < ActiveRecord::Base
  has_one                       :coordinate, :as => :coordinatable, :dependent => :destroy
  validates_presence_of         :name
  accepts_nested_attributes_for :coordinate

  def show_name(c_id)
    name
  end

  def city
    coordinate.city
  end

  def city_obj
    city = City.find_by_name(name)
  end
require 'memoist'
  class << self
    extend Memoist
    # extend                ActiveSupport::Memoizable
    def list(countries=[])
      hubs = countries.blank? ? self.all : 
                      Coordinate.where(:state => State.states_for(countries), :coordinatable_type => 'Hub').
                                 includes(:coordinatable).
                                 map(&:coordinatable).compact
      hubs.collect { |h| [h.name, "Hub|#{h.id}"] }
    end
    
    memoize :list
  end

  def validate
    if coordinate
      if coordinate.city.blank?
        errors.add(:base, "City can not be blank")
      end
      if coordinate.pin.present? && !coordinate.pin.gsub(/\s+/, '').match(/(\d){6}/)
        errors.add(:base, "Pin must be of 6 digits")
      end
      if coordinate.state.blank?
        errors.add(:base, "State should be specified")
      end
    else
      errors.add(:base, "Coordinate can not be blank") #ie, hub always requires a coordinate associated with it
    end
  end
end

# == Schema Information
#
# Table name: hubs
#
#  id         :integer          not null, primary key
#  name       :string(255)
#  created_at :datetime
#  updated_at :datetime
#
