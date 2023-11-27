function SXFormHorizontal(props) {
  var Form = ReactBootstrap.Form;
  var Col = ReactBootstrap.Col;

  
  return (
    <Form horizontal={props.horizontalValue} className="full_width">
      <SXFormGroup controlId="heading"> 
        <Col sm="4" className="h4">
          {props.heading}
        </Col>
      </SXFormGroup>
      {props.children}
      <SXFormGroup>
     <Col sm={{ span: 2, offset: 10 }}>
         {props.hideSubmitButton ? null : <SXButton submitName={props.submitName} onClick = {(e)=>props.onSubmit(e)} />} 
      </Col>
       </SXFormGroup>
    </Form>
  );  
}

function SXButton(props) {
  var Button = ReactBootstrap.Button;
  return <span className="button"><button id={props.id} title={props.title} type="submit" onClick= {(e) => props.onClick(e)}>{props.submitName ? props.submitName : "Submit"}</button></span>;
}

function SXFormGroup(props) {
  var FormGroup = ReactBootstrap.FormGroup;
  var Row = ReactBootstrap.Row;
  return (
    <FormGroup controlId = {props.controlId} >
    <Row>
      {props.children}
     </Row>
    </FormGroup>
  );
}

function SXFieldGroup(props) {
  var FormGroup = ReactBootstrap.FormGroup;
  var ControlLabel = ReactBootstrap.ControlLabel;
  var FormControl = ReactBootstrap.FormControl;
  var HelpBlock = ReactBootstrap.HelpBlock;
  var FormLabel = ReactBootstrap.FormLabel;
  var Col = ReactBootstrap.Col;
  var Row = ReactBootstrap.Row;
  let columnwidth = props.label? 8 : 12;
   let required = props.mandatory? 'required': '';
 
  return (

    <FormGroup controlId={props.id} className={required}>
    <Row >
    { props.label ? (  <FormLabel column sm="4"  >
        {props.label}
         {props.mandatory?  <span className="crimson tipsy_tag" >* </span> : null}
      </FormLabel>):null
    }
     
      <Col sm={columnwidth}>
        <FormControl 
          type={props.type}
          disabled={props.disabled} name={props.name}
          title={props.title ? props.title :''}
          placeholder={props.placeholder} defaultValue={props.defaultValue} value={props.value} onChange = {(e) => props.onChange(e)} />
          {props.errors && props.errors.length ? <span className="so_error">{props.errors}</span>: props.hint ? <span> {props.hint} </span> : null}
          
      </Col>

   </Row>
    </FormGroup>
  );
}

function SXLabelGroup(props) {
  var FormGroup = ReactBootstrap.FormGroup;
  var ControlLabel = ReactBootstrap.ControlLabel;
  var FormControl = ReactBootstrap.FormControl;
  var HelpBlock = ReactBootstrap.HelpBlock;
  var Col = ReactBootstrap.Col;
  var Row = ReactBootstrap.Row;
  var FormLabel = ReactBootstrap.FormLabel;
  return (
    <FormGroup controlId = {props.id} >
    <Row >
      <FormLabel column sm="4" >
        {props.label}

      </FormLabel>
      <Col sm={8}  >
        {props.value} 
      </Col>
    </Row>
    </FormGroup>
  );
}


function SXCheckBoxGroup(props){
 
  var FormGroup = ReactBootstrap.FormGroup;
  var ControlLabel = ReactBootstrap.ControlLabel;
  
  var FormControl = ReactBootstrap.FormControl;
  var Col = ReactBootstrap.Col;
 
  var Row = ReactBootstrap.Row;
  var FormCheck = ReactBootstrap.FormCheck;
  var FormLabel = ReactBootstrap.FormLabel;
  let columnwidth = props.label? 8 : 12;
  
  return(
    <FormGroup controlId="{props.id}">
    <Row >
      <FormLabel column sm="4">
        {props.label}
         {props.mandatory?  <span className="crimson tipsy_tag" >* </span> : null}
      </FormLabel>
      <Col sm={columnwidth}>
      { props.mandatory?
       (<FormCheck required type="checkbox"  disabled = {props.disabled} name={props.name} checked= {props.checked} onChange = {(e) => props.onChange(e)} />) :
      (<FormCheck type="checkbox"  name={props.name} disabled= {props.disabled} checked= {props.checked} onChange = {(e) => props.onChange(e)} />)
       
      }
      </Col>
      </Row>
    </FormGroup>

  );
}

//For detail views where there is no form
function SXLabelAndValue(props) {
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  var Form = ReactBootstrap.Form;
  return (
    <Row className="mb-1">
      <Col sm="4" style={{fontWeight:900}}>
        {props.label}:{props.mandatory?  <span className="crimson tipsy_tag" >* </span> : null}
      </Col>
      <Col sm="8">
        {(props.link && props.value) ?  <a href={props.link} > {props.value} </a>: "" }
        {(!props.link && props.value) ? props.value : ""}
      </Col>
    </Row>
  );
}

function SXMultiLineEdit(props) {
  var FormGroup = ReactBootstrap.FormGroup;
  var ControlLabel = ReactBootstrap.ControlLabel;
  var FormControl = ReactBootstrap.FormControl;
  var HelpBlock = ReactBootstrap.HelpBlock;
  var FormLabel = ReactBootstrap.FormLabel;
  var Col = ReactBootstrap.Col;
  var Row = ReactBootstrap.Row;
  let columnwidth = props.label? 8 : 12
 
  return (

    <FormGroup controlId={props.id}>
    <Row>
    { props.label ? (  <FormLabel column sm="4"  >
        {props.label}
        {props.mandatory? <span className="crimson tipsy_tag">*</span>:null}
      </FormLabel>):null
    }
     
      <Col sm={columnwidth}>
      
        <FormControl as={"textarea"} rows="3" name={props.name} disabled={props.disabled} placeholder={props.placeholder} defaultValue={props.defaultValue} value={props.value} onChange = {(e) => props.onChange(e)} />
        
        {props.errors && props.errors.length? <span className="so_error">{props.errors}</span>:null}
        
      </Col>
   </Row>
    </FormGroup>
  );
}

function SXFileSelectGroup(props) {
  var FormGroup = ReactBootstrap.FormGroup;
  var ControlLabel = ReactBootstrap.ControlLabel;
  var FormControl = ReactBootstrap.FormControl;
  var HelpBlock = ReactBootstrap.HelpBlock;
  var FormLabel = ReactBootstrap.FormLabel;
  var Col = ReactBootstrap.Col;
  var Row = ReactBootstrap.Row;
  let columnwidth = props.label? 6 : 8
 
  return (

    <FormGroup controlId={props.id}>
    <Row>
    { props.label ? (  
      <FormLabel column sm="4"  >
        {props.label}
      </FormLabel>):null
    }
      <Col sm={columnwidth}>
        <FormControl type="file" encType="multipart/form-data" name={props.name} onChange = {(e) => props.onChange(e)} />
      </Col>
   </Row>
    </FormGroup>
  );
}


const validateForm = (errors) => {
  let valid = true;
  Object.values(errors).forEach(
    // if we have an error string set valid to false
    (val) => {
      if(Array.isArray(val)){
        Object.values(val).forEach((err) => {err.length > 0 && (valid = false)});

      }
      else{
        val.length > 0 && (valid = false)
      }
    } 
  );
  return valid;
}
function SXCheckBoxAndLabelGroup(props){
 
  var FormGroup = ReactBootstrap.FormGroup;
  var ControlLabel = ReactBootstrap.ControlLabel;
  
  var FormControl = ReactBootstrap.FormControl;
  var Col = ReactBootstrap.Col;
 
  var Row = ReactBootstrap.Row;
  var FormCheck = ReactBootstrap.FormCheck;
  var FormLabel = ReactBootstrap.FormLabel;
  let columnwidth = props.label? 8 : 12;
  var fontColor = props.fontColor? props.fontColor : '#333';
  
  return(
    <FormGroup controlId="{props.id}">
    <Row >
      
      <Col sm={columnwidth}>
      { props.mandatory?
       (<FormCheck required type="checkbox"  name={props.name} checked= {props.checked} onChange = {(e) => props.onChange(e)} />) :
      (<FormCheck type="checkbox"  name={props.name} checked= {props.checked} onChange = {(e) => props.onChange(e)} />)
       
      }
      </Col>
      <FormLabel style={{color: fontColor}} column sm="4">
        {props.label}
         {props.mandatory?  <span className="crimson tipsy_tag" >* </span> : null}
      </FormLabel>
      </Row>
    </FormGroup>

  );
}
