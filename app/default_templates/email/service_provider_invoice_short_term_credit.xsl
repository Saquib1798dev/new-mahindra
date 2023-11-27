
<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/invoice">
    <html>
      <head>
          <style type="text/css">
              html, body
              {
                  font-family: Calibri;
                  font-size: 11.0pt;
                  color: #585B5C;
              }
              .table, td, th, a
              {
                font-family: Calibri;
                     font-size: 11.0pt;
              }
         </style>
      </head>
      <body>
<table>
<tr><td colspan='2' style="width:100%;">Hello,</td></tr>

<tr><td colspan='2' style="width:100%;">Invoice has beedn marked as Short Term Credit by <xsl:value-of select="event-creator/name"/><br/><br/></td></tr>

<tr><td colspan='2' style="width:100%;">--<br/>
For more details on the invoice, please check invoice online.</td></tr>
<tr><td>--</td></tr>
<tr><td>Powered by www.shipx.in</td></tr>
</table>
</body>
</html>

</xsl:template>
</xsl:stylesheet>

