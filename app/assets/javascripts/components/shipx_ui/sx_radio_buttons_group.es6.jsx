class SXRadioButtonGroup  extends React.Component {

  constructor(props) {
    super(props);
    
  }

  onChange(e, index) {
   
    this.setState({[e.target.name]: e.target.value})
    this.props.onChange(e, index);
  }

 render()  {
  var FormGroup = ReactBootstrap.FormGroup;
  var ControlLabel = ReactBootstrap.ControlLabel;
  var FormControl = ReactBootstrap.FormControl;
  var Col = ReactBootstrap.Col;
  var Row = ReactBootstrap.Row;
  var FormLabel = ReactBootstrap.FormLabel;
  var FormCheck = ReactBootstrap.FormCheck;
  var Radio = ReactBootstrap.Radio;
  return(
    <FormGroup controlId={ this.props.id == undefined ? "{this.props.id}" : this.props.id} >
    <Row>

       <FormLabel column sm="4">
        {this.props.label}
         {this.props.mandatory? (<span className="crimson tipsy_tag" >* </span>): null}
      </FormLabel>
      <Col sm="8">
        {
            (this.props.items).map((option, index) => {
            return (<FormCheck inline key= {`radio_button_${index}`} id={`radio_button_${index}`} name={this.props.name} label = {option.label} type = "radio" disabled={option.disabled} checked = {option.checked} onChange={(e)=> this.onChange(e, index)}/>)
            })
        }
        
      </Col>
      </Row>
    </FormGroup>
  );
}
}
