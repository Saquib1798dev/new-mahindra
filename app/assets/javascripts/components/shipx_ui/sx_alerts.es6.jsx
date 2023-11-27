function SXAlertDismissable(props) {
  
  var Alert = ReactBootstrap.Alert;
  var Button = ReactBootstrap.Button;

  if(props.showAlert){
    return (
        <Alert variant={props.variant} onDismiss={props.handleDismiss}  >
          <h4 >Alert!</h4>
          <p>
            {props.message}
          </p>
          <hr/>
          <div className="d-flex justify-content-end">
            <Button variant={props.variant} onClick={props.onOkClick}>Ok</Button>
            
            <Button onClick={props.handleDismiss}>Cancel</Button>
          </div>
        </Alert>
      );
   }
   return <div/>

}

function SXModal(props) {
  var Modal = ReactBootstrap.Modal;
  var Button = ReactBootstrap.Button;
  
  
  return (
    
      <Modal dialogClassName={props.dialogClassName? props.dialogClassName: ''} centered show={props.showAlert} onHide={props.handleDismiss} >
        <Modal.Header closeButton style={{backgroundColor: '#EAEAE8'}}>
          <Modal.Title>{props.title}</Modal.Title>
        </Modal.Header>
        { props.children? <Modal.Body>{props.children}</Modal.Body>: null}
        <Modal.Footer>
          
         { props.showOKButton ?  <span className="button"> <button variant="primary" onClick={props.onOkClick}>
            {props.okButtonTitle? props.okButtonTitle: "Submit"}
          </button></span> : null}
        </Modal.Footer>
      </Modal>
    
  );
}

class SXToast extends React.Component {
 
  render(){
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;
    var Toast = ReactBootstrap.Toast;
    var Container = ReactBootstrap.Container
    return(
      <Container fluid={true}>
       <Row >
          <Col sm={12}>
            <Toast style={{maxWidth : '100%', marginTop:'5px', marginBottom: '5px', backgroundColor: '#E0ECFF'}} onClose={this.props.onCloseToast} show={this.props.show} delay={10000} autohide>
              <Toast.Header style={{backgroundColor: '#E0ECFF', fontColor:'black'}}>
                  <strong className="mr-auto">{this.props.message}</strong>
            
              </Toast.Header>
         
             </Toast>
          </Col>
       </Row>
       </Container>
      );
  }
  

}


