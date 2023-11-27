<xsl:stylesheet version="1.0" 
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/user">
Your password has been reset.<br/>
Here are your authentication credentials:<br/>
username: <xsl:value-of select="email" /><br/>
password: <xsl:value-of select="password" /><br/>
<br/>

Please click here to login and start using the system: <xsl:value-of select="host" />
<br/>
</xsl:template>
</xsl:stylesheet>
