<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="challan">
<p>
Hello,<br/><br/>

Please find attached Challan for Vehicle Number <xsl:value-of select="vehicle-number" />[<xsl:value-of select="truck-category"/>].<br/>
VHC Number <xsl:value-of select="number" /><br/><br/>

--<br/>
Powered by www.shipx.in<br/>
</p>
</xsl:template>
</xsl:stylesheet>

