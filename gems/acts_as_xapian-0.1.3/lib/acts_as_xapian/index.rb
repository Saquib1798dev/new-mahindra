module ActsAsXapian
  class Index
    # Use thread-safe class attributes
    mattr_accessor :db_path, :init_values, :config, :stemmer

    # Initialize class attributes
    self.init_values = []

    class << self
      ######################################################################
      # Initialization
      def init(classname = nil, options = nil)
        # Store class and options for use later, when opening the database in readable_init
        init_values << [classname, options] unless classname.nil?
      end

      # Reads the config file (if any) and sets up the path to the database
      def prepare_environment
        return if db_path.present?

        # Determine the Rails environment
        environment = Rails.env
        raise "Rails environment is not set, so ActsAsXapian cannot find the correct database" if environment.blank?

        # Load configuration from YAML file if it exists
        config_file = Rails.root.join('config', 'xapian.yml')
        self.config = if File.exist?(config_file)
                        YAML.load_file(config_file).fetch(environment, {})
                      else
                        {}
                      end

        # Determine the base path for the database
        db_parent_path = if config['base_db_path'].present?
                           Rails.root.join(config['base_db_path'])
                         else
                           Rails.root.join('db', 'xapiandbs')
                         end

        # Create the directory for Xapian databases if it doesn't exist
        FileUtils.mkdir_p(db_parent_path) unless Dir.exist?(db_parent_path)

        self.db_path = db_parent_path.join(environment).to_s

        # Initialize the stemmer (defaults to English)
        stem_language = config.fetch('stem_language', 'english')
        self.stemmer = Xapian::Stem.new(stem_language)
      end
    end
  end
end