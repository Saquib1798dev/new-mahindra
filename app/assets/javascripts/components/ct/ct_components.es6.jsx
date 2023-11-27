class DatePicker extends React.Component {
  componentDidMount() {
    var date = this.props.defaultVal ? new Date(this.props.defaultVal) : new Date();
    this.$el = $(this.el);
    date_picker1_self = this;
    options = {date: date, input: {element: '#'+this.$el.prop("id"), format: 'dd-MMM-yyyy'}}
    if(this.props.showTime){
      options['input']['format'] = 'dd-MMM-yyyy HH:mm A'
      options['timepicker'] = {layoutType: 'tab', inputType: 'spinbox'}
    }
    if(this.props.startAt || this.props.endAt){
      var start_date = new Date(date.setTime( date.getTime() - (90 * 86400000) ));
      var end_date = new Date(date.setTime( date.getTime() + (90 * 86400000) ));
      options['selectableRanges'] = [[new Date(this.props.startAt || start_date), new Date(this.props.endAt || end_date)]]
    }
    datepicker = new tui.DatePicker('#'+this.$el.prop("id").replace('datepicker', 'datepicker-wrapper'), options);
    datepicker.on('change', this.handleChange.bind(this));
  }
  
  handleChange() {
    event.target.value = this.$el.prop("value");
    if(this.props.onChange != undefined){
      this.props.onChange(event);
    }
  }
  
  render() {
    var new_id = this.props.id || new Date().getTime().toString();
    return (
        <span className={this.props.className}> {this.props.label} 
          <Form.Control  ref={el => this.el = el}  title = {this.props.title} style={{width: this.props.width, display: "inherit"}} name={this.props.name} id={"datepicker-" + new_id} />
          <div id={"datepicker-wrapper-" + new_id} style={{'position': this.props.position || 'fixed', 'top': this.props.top || '0', 'left': this.props.left || 'auto', 'zIndex': '100'}}></div>
        </span>
    );
  }
}

class Chosen extends React.Component {
  componentDidMount() {
    this.$el = $(this.el);
    this.$el.chosen();

    this.handleChange = this.handleChange.bind(this);
    this.$el.on('change', this.handleChange);
  }
  
  componentDidUpdate(prevProps) {
    if (prevProps.children !== this.props.children) {
      this.$el.trigger("chosen:updated");
    }
    if(prevProps.items !== this.props.items && this.props.onChange){
       this.$el.off('change', this.props.onChange.bind(this));
       this.$el.trigger("chosen:updated");
    }
    
  }

  componentWillUnmount() {
    this.$el.off('change', this.handleChange);
    this.$el.chosen('destroy');
  }
  
  handleChange(e) {
    this.props.onChange(e.target);
  }
  
  render() {
    return (
        <span className={this.props.className}> {this.props.label}
        <select style={{width: this.props.width}} className="Chosen-select" ref={el => this.el = el} id={this.props.id} defaultValue={this.props.defaultVal} multiple={this.props.multiple}  name={this.props.name} >
          {
            (this.props.items).map((option, index) => {
            return (<option key={index} value={option.value}>{option.label}</option>)
            })
        }
        </select>
        </span>
    );
  }
}

function HashtoParams(obj) {
  var str = "";
    for (var key in obj) {
      if ((encodeURIComponent(obj[key]) != "") && (encodeURIComponent(obj[key]) != "undefined") && (encodeURIComponent(obj[key]) != "null") && (encodeURIComponent(obj[key]) != null)){
        if (str != "") {
            str += "&";
        }
        str += key + "=" + encodeURIComponent(obj[key]);
      }
    }
  return str;
}

function dateToYMD(date) {
    var strArray=['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    var d = date.getDate();
    var m = strArray[date.getMonth()];
    var y = date.getFullYear();
    return '' + (d <= 9 ? '0' + d : d) + '-' + m + '-' + y;
}

function humanize(str) {
  return str.trim().split(/\s+/).map(function(str) {
    return str.replace(/_/g, ' ').replace(/\s+/, ' ').trim();
  }).join(' ').toLowerCase().replace(/^./, function(m) {
    return m.toUpperCase();
  });
}