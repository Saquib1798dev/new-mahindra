require File.dirname(__FILE__) + '/../test_helper'

class CoreExtTest < ActiveSupport::TestCase
  test "array not_empty method" do
    assert [0,1].not_empty?
    assert_equal false, [].not_empty?
    assert Company.all.not_empty?
    assert_equal false, State.find_all_by_name('AP').not_empty?
  end

  test "array exclude method" do
    assert [0,1].exclude?(2)
    assert_equal false, [0,1].exclude?(1)
    assert_equal false, Company.all.exclude?(companies(:transtech))
    assert Transtech.all.exclude?(companies(:venky))
  end

  test "string sanitize method" do
    assert_equal "ruby", "ruby".sanitize!
    assert_equal "RuBy", " RuBy".sanitize!
    assert_equal "ruby", " ruby".sanitize!
    assert_equal "ruby", " ruby ".sanitize!
    assert_equal "ruby", "ruby         ".sanitize!
    assert_equal "ruby", "         ruby         ".sanitize!
    assert_equal "ruby on rails", "  ruby on rails         ".sanitize!
    assert_equal "with  two  spaces", "  with  two  spaces  ".sanitize!
    assert_equal "with  TWO  spaces", "  with  TWO  spaces  ".sanitize!
  end

  test "downcase_and_remove_spaces method" do
    assert_equal "", "".downcase_and_remove_spaces
    assert_equal "madhyapradesh", "  Madhya  Pradesh".downcase_and_remove_spaces
    assert_equal "madhyapradesh", "Madhya  Pradesh".downcase_and_remove_spaces
    assert_equal "madhyapradesh", "madhya  Pradesh".downcase_and_remove_spaces
    assert_equal "madhyapradesh", "MADHYA  Pradesh".downcase_and_remove_spaces
  end
end
