
module ActsAsXapian
  class ReadableIndex < Index
    cattr_accessor :available_indices, instance_accessor: false
    self.available_indices = {}

    attr_reader :enquire, :query_parser, :values_by_prefix

    # Takes an array of model classes and returns an index object to be
    # used for searching across the given models
    def self.index_for(models)
      index_key = models.map(&:to_s).sort.join('---')
      available_indices[index_key] ||= begin
        index = new(models)
        index.reset_enquire!
        index
      end
    end

    # Opens the database for reading and builds the query parser
    def initialize(models)
      unless ActsAsXapian.bindings_available
        raise NoXapianRubyBindingsError, "Xapian Ruby bindings not installed"
      end
      raise "acts_as_xapian hasn't been called in any models" if self.class.init_values.empty?

      self.class.prepare_environment

      begin
        @db = Xapian::Database.new(self.class.db_path)
        @enquire = Xapian::Enquire.new(@db)
      rescue IOError
        raise "Xapian database not opened; have you built it with rake xapian:rebuild_index?"
      end

      init_query_parser(models)
    end

    # Creates a new search session
    def reset_enquire!
      @db.reopen # Grabs the latest DB updates
      @enquire = Xapian::Enquire.new(@db)
    rescue IOError
      raise "Xapian database not opened; have you built it with rake xapian:rebuild_index?"
    end

    protected

    # Initializes the query parser
    def init_query_parser(models)
      @query_parser = Xapian::QueryParser.new
      @query_parser.stemmer = self.class.stemmer
      @query_parser.stemming_strategy = Xapian::QueryParser::STEM_SOME
      @query_parser.database = @db
      @query_parser.default_op = Xapian::Query::OP_AND

      @terms_by_capital = {}
      @values_by_number = {}
      @values_by_prefix = {}
      @value_ranges_store = []

      models.each do |klass|
        options = klass.xapian_options
        setup_terms(options[:terms] || [])
        setup_values(options[:values] || [])
      end

      @values_by_prefix.freeze # Ensure immutability
    end

    private

    def setup_terms(terms)
      terms.each do |term|
        validate_term(term)
        @terms_by_capital[term[1]] = term[2]
        @query_parser.add_prefix(term[2], term[1])
      end
    end

    def validate_term(term)
      raise "Use up to 3 single capital letters for term code" unless term[1].match?(/^[A-Z]{1,3}$/)
      raise "M and I are reserved for use as the model/id term" if %w[M I].include?(term[1])
      raise "model and modelid are reserved for use as the model/id prefixes" if %w[model modelid].include?(term[2])
      raise "Z is reserved for stemming terms" if term[1] == "Z"
      if @terms_by_capital.key?(term[1]) && @terms_by_capital[term[1]] != term[2]
        raise "Already have code '#{term[1]}' in another model but with different prefix '#{@terms_by_capital[term[1]]}'"
      end
    end

    def setup_values(values)
      values.sort_by { |value| value[3] == :number ? 0 : 1 }.each do |value|
        validate_value(value)

        unless @values_by_number.key?(value[1])
          value_range = create_value_range(value)
          @query_parser.add_valuerangeprocessor(value_range)
          @value_ranges_store << value_range # Prevent GC
        end

        @values_by_number[value[1]] = value[2]
        @values_by_prefix[value[2]] = value[1]
      end
    end

    def validate_value(value)
      unless value[1].is_a?(Integer)
        raise "Value index '#{value[1]}' must be an integer, is #{value[1].class}"
      end
      if @values_by_number.key?(value[1]) && @values_by_number[value[1]] != value[2]
        raise "Already have value index '#{value[1]}' in another model but with different prefix '#{@values_by_number[value[1]]}'"
      end
      if value[3] == :number && @values_by_prefix.key?(value[2]) && @values_by_prefix[value[2]] != value[1]
        raise "Already have value prefix '#{value[2]}' in another model but with different index '#{@values_by_prefix[value[2]]}'"
      end
    end

    def create_value_range(value)
      case value[3]
      when :date
        Xapian::DateValueRangeProcessor.new(value[1])
      when :string
        Xapian::StringValueRangeProcessor.new(value[1])
      when :number
        Xapian::NumberValueRangeProcessor.new(value[1], "#{value[2]}:", true)
      else
        raise "Unknown value type '#{value[3]}'"
      end
    end
  end
end
