class SXSelectGroup  extends React.Component {

  constructor(props) {
    super(props);
    className = (this.props.className != undefined ? this.props.className : "")  + " " +  (this.props.chosen ? "chosen-select" : "");
    this.state = { className: className };
    this.onChange = this.onChange.bind(this);
  }

  componentDidMount() {
    if (this.props.chosen) { 
      $(this.refs.selectRef).chosen();
    }
    $(this.refs.selectRef).on('change', this.onChange);
  }

  componentDidUpdate(prevProps) {
    if (this.props.chosen) {
     
      if (prevProps.items.length !== this.props.items.length)  {
        this.refs.selectRef.trigger("chosen:updated");
      } else {
        for (i=0; i++; i< this.props.items.length) {
          if (this.props.items[i] !== prevProps.items[i]) {
            $(this.refs.selectRef).trigger("chosen:updated");
           break;
          }
        }
      }
    }
  }

  onChange(e) {
    this.props.onChange(e);
  }

 render()  {
  var FormGroup = ReactBootstrap.FormGroup;
  var ControlLabel = ReactBootstrap.ControlLabel;
  var FormControl = ReactBootstrap.FormControl;
  //var FormControl = ReactBootstrap.FormControlFeedBack;
  var Col = ReactBootstrap.Col;
  var Row = ReactBootstrap.Row;
  var FormLabel = ReactBootstrap.FormLabel;

  return(
    <FormGroup controlId={ this.props.id == undefined ? "{this.props.id}" : this.props.id} >
    <Row>

       {this.props.label ? (<FormLabel column sm="4">
        {this.props.label}
         {this.props.mandatory? (<span className="crimson tipsy_tag" >* </span>): null}
      </FormLabel>) : null
    }
      <Col sm="8">
        <FormControl disabled={this.props.disabled} as="select" className={this.state.className} defaultValue={this.props.defaultVal} multiple={this.props.multiple || false} placeholder="Select" ref="selectRef"  name={this.props.name} >
        {
            (this.props.items).map((option, index) => {
            return (<option key={index} value={option.value}>{option.label}</option>)
            })
        }
        </FormControl>
       
      {this.props.errors && this.props.errors.length? <span className="so_error">{this.props.errors}</span>:null}
      </Col>
      </Row>
    </FormGroup>
  );
}
}
