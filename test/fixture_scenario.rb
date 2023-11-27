# Monkey patching ActiveSupport::TestCase to support fixture loading from a
# different directory.
module ActiveSupport
  class TestCase 
    def self.scenario(scenario_name)
      scenario_name = scenario_name.to_s
      Fixtures.reset_cache
      directory = File.dirname(__FILE__)+'/fixtures/scenarios/'+scenario_name+'/'
      table_names = Dir.glob(File.join(directory, '*.{yml,csv}'))
      table_names.each do |table_name|
        table_name = File.basename(table_name, '.*')
        Fixtures.create_fixtures(directory, table_name)
      end
    end
  end
end
