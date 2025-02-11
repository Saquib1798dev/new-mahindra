class State < ActiveRecord::Base
  extend                SimpleCache # defined in lib
  before_save           'self.class.flush_all_cache'
  SELECT_STATE          = 'Select State'
  validates_presence_of :name
  validates_presence_of :country_code

  require 'memoist'
  class << self
    extend Memoist
    # extend                ActiveSupport::Memoizable
  
    def country_code_for(state)
      state_country_map[state].try(:first)
    end

    def code_for(state)
      state_code_map[state].try(:first)
    end
  
    def list(countries=[])
      countries.present? ? states_for(countries) : state_country_map.keys
    end

    def selection_list_with_country(countries=[])
      _list = []
      _map = countries.present? ? country_state_map.select{|k, v| countries.include?(k) } : country_state_map
      _map.map { |k, v| v.map { |state| _list.push(["#{state} (#{k})", state]) } }
      _list.sort_by { |state, desc| state.strip }.unshift(SELECT_STATE)
    end

  
    def selection_list(countries=[])
      list(countries).clone.unshift(SELECT_STATE)
    end

    def country_with_prefix
      data = File.read("#{Rails.root}/public/country_prefix.json")
      json = JSON.parse(data) 
      json.collect{ |s| [s["code"]+" "+s["dial_code"], s["code"]]  }.sort.uniq                                                                                      
    end
  
    def list_for_comparison_and_select(countries=[])
      list(countries).collect { |s| [s.downcase_and_remove_spaces, s]  }
    end
  
    def get_state_name(query_state, countries=[])
      if query_state.present?
        state_name = query_state.downcase_and_remove_spaces.gsub(/&/, 'and')
        list_for_comparison_and_select(countries).select { |s| s[0] == state_name }.collect { |s| s[1] }.first
      end
    end

    def state_code_map
      Hash.new.tap do |h| 
        all.each do |s| 
          h[s.name] = (h[s.name] || []).push(s.code) 
        end 
      end
    end

    def state_country_map
      Hash.new.tap do |h| 
        all.each do |s| 
          h[s.name] = (h[s.name] || []).push(s.country_code) 
        end 
      end
    end
  
    def country_state_map
      Hash.new.tap do |h| 
        all.each do |s| 
          h[s.country_code] = (h[s.country_code] || []).push(s.name) 
        end 
      end
    end

    def states_for(countries)
      Array.new.tap do |a| 
        countries.each do |country|
          a.push(*country_state_map[country]) if country_state_map.key?(country)
        end 
      end.compact.uniq
    end

    memoize :state_country_map, :country_state_map, :list, :selection_list, :list_for_comparison_and_select, :get_state_name
  end

  def get_capital_city
    City.find_by_state_and_is_capital(self.name, true).presence || City.find_by_state(self.name)
  end
end

# == Schema Information
#
# Table name: states
#
#  id                 :integer          not null, primary key
#  name               :string(50)
#  country_code       :string(2)
#  code               :string(5)
#  is_union_territory :boolean          default(FALSE)
#
# Indexes
#
#  index_states_on_id    (id)
#  index_states_on_name  (name)
#
