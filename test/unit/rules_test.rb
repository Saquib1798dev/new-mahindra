require File.dirname(__FILE__) + '/../../lib/rules.rb'
require File.dirname(__FILE__) + '/../test_helper'

class Rateable
  def initialize(hash = {})
    hash.keys.each do |k|
      send(k, hash[k])
    end
  end
  attr_accessor :weight, :distance, :origin,
    :destination, :service, :service_option, :charges
end

class RulesTest < ActiveSupport::TestCase
  def testrules
    rules = "ShipX::Rules::RuleSet.new do
      rule 'Weight > min_wt' do
        condition do |rateable|
          rateable.weight > min_wt
        end
        action do |rateable|
          rateable.charges = rateable.weight
        end
      end
    end"
=begin

      rule 'always_true' do
        condition { |rateable| true }
        action { |rateable| rateable.charges = rateable.weight }
      end
    end"
=end
    min_wt = 99
    evaled_rules = instance_eval(rules)
    r = Rateable.new()
    r.weight = 100;
    evaled_rules.assert(r)
    assert_equal(100,r.charges)

=begin
    r.weight = 80;
    evaled_rules.assert(r)
    assert_equal(80,r.charges)
=end
  end
end
