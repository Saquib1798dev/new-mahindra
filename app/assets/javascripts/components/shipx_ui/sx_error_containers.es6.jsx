const ErrorContainer =(props)=>{
   var Card = ReactBootstrap.Card;

   var i;
   return (
    <Card  style={{ backgroundColor: '#FFF9D8',  margin: '10px', width: 'auto' }}>
    <Card.Body>
      <Card.Title className="h6"><React.Fragment>{props.title? props.title : "The following errors prevented the form from being submitted" }</React.Fragment></Card.Title>
      <ol type="1">
      <Card.Text className="so_error_list">
      
        {Object.keys(props.errors).map((error,index)  => ( 
         (props.errors[error].length>0)? ( 
          (Array.isArray(props.errors[error]) ? (
            <React.Fragment key={index}>
            { 

              props.errors[error].filter(it=> it!='').map((item,i)=>
               <li
                key = {item.concat(i)}
                id={item}>
                {item}
                </li>)
              
            }</React.Fragment>
          ) : 
          (
            <li 
              key={index}
              id={error} >
              {props.errors[error]}
            </li>
          )
        )):null))
      }
        </Card.Text>
        </ol>
        </Card.Body>
      </Card>
      );
  
}