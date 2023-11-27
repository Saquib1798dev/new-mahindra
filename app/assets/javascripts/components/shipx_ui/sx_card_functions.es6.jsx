function SXCard(props) {
  
  var Card = ReactBootstrap.Card;
   var Row= ReactBootstrap.Row;
   var Col = ReactBootstrap.Col;

   return (
    <Card bg={props.background} style={{ width: 'auto' }}>
    
      <Card.Body>
      <Card.Title >
      <Row>

      <Col sm="11"> {props.title}</Col>
      <Col sm="1"  > <i className="fa fa-edit fa-fw" title={props.editButtonTitle} aria-hidden="true" onClick={(e)=>props.onClick(e)} />
      </Col>
      </Row></Card.Title>
      </Card.Body>
      </Card>
      );

}