require File.dirname(__FILE__) + '/../test_helper'

class CompanyRelationTest < ActiveSupport::TestCase
  def setup
    @flower = companies(:flower)
    @eshop  = companies(:eshop)
  end

  test "allowed_service_provders" do
    assert 1, @flower.allowed_service_providers
    assert 0, @eshop.allowed_service_providers
  end
end

# == Schema Information
#
# Table name: company_relations
#
#  id                  :integer(4)      not null, primary key
#  first_company_id    :integer(4)
#  second_company_id   :integer(4)
#  created_at          :datetime
#  updated_at          :datetime
#  creator_id          :integer(4)
#  updater_id          :integer(4)
#  is_primary_customer :boolean(1)
#

