class SXDatePicker extends React.Component {
  componentDidMount() {
    this.$el = $(this.el);
    date_picker1_self = this;
    options = {date: this.props.noDefault ? null : new Date(this.props.defaultVal || new Date().toLocaleString()), input: {element: '#'+this.$el.prop("id"), format: 'dd-MMM-yyyy'}}
    if(this.props.showTime){
      options['input']['format'] = 'dd-MMM-yyyy HH:mm A'
      options['timepicker'] = {layoutType: 'tab', inputType: 'spinbox'}
    }
    datepicker = new tui.DatePicker('#'+this.$el.prop("id").replace('datepicker', 'datepicker-wrapper'), options);
    datepicker.on('change', this.handleChange.bind(this));
  }
  
  handleChange() {
    event.target.value = this.$el.prop("value");
    event.target.name = this.$el.prop("name");
    if(this.props.onChange != undefined){
        this.props.onChange(event);
    }
  }
  
  render() {
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;
    var FormGroup = ReactBootstrap.FormGroup;
    var FormControl = ReactBootstrap.FormControl;
    var new_id = this.props.id || new Date().getTime().toString();
    return (
      <FormGroup>
      <Row>
      {this.props.label ? <Col sm="4">
        <span className={this.props.className}> {this.props.label} </span>
        {this.props.mandatory?  <span className="crimson tipsy_tag"><b>*</b></span>:null}
      </Col> : null }
      <Col sm={this.props.label? "8" : "12"}>
          <FormControl type={"text"} disabled={this.props.disabled} style={{width: this.props.width}} 

          ref={el => this.el = el} defaultValue={this.props.defaultVal} 
          name={this.props.name} id={"datepicker-" + new_id}
          />
          {this.props.errors && this.props.errors.length? <span className="so_error">{this.props.errors}</span>:null}
          <div id={"datepicker-wrapper-" + new_id} style={{'position': 'relative', 'zIndex': '10'}}></div>
      </Col>
      </Row>
      </FormGroup>
    );
  }
}