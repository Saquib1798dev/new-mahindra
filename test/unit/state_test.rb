require File.dirname(__FILE__) + '/../test_helper'

class StateTest < ActiveSupport::TestCase
  test "list method should contain all the states" do
    state_names = State.list
    assert_equal State.all.size, state_names.size
    assert_equal 35, State.list.size # number of states
    all_state_names = State.all.map {|s| s.name }
    assert_equal all_state_names, State.list
  end

  test "should be invalid without name" do
    assert_no_difference 'State.count' do
      s = State.new()
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:name)
    end
  end

  test "get_state_name" do
    assert_equal "Madhya Pradesh", State.get_state_name('madhya pradesh')
    assert_equal "Madhya Pradesh", State.get_state_name('madhyapradesh')
    assert_equal "Madhya Pradesh", State.get_state_name('madhya Pradesh')
    assert_equal "Madhya Pradesh", State.get_state_name('MADHYA pradesh')
    assert_equal "Madhya Pradesh", State.get_state_name('  madhya PrAdEsH')
    assert !State.get_state_name('mp')
    assert !State.get_state_name('nayi dilli')
    assert !State.get_state_name(nil)
  end
end

# == Schema Information
#
# Table name: states
#
#  id   :integer(4)      not null, primary key
#  name :string(255)
#

