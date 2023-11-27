<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html"/>
<xsl:template match="/eventable">
    <html>
      <head>
        <style type="text/css">
          html, body
          {
            font-family: Arial, sans-serif;
            font-size: 11.0pt;
            color: #585B5C;
          }
        </style>
      </head>
      <body>
        <p><strong>Hello,</strong></p>
        <p><b>Consignment <xsl:value-of select="number"/> is <xsl:value-of select="event-description"/></b></p>
      </body>
    </html>
</xsl:template>
</xsl:stylesheet>