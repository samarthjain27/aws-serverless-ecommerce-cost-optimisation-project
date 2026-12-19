const config = {
  apiUrl: "https://k6pn80ps60.execute-api.ap-south-1.amazonaws.com",
  userPoolId: "ap-south-1_PvfjtlqL6",
  clientId: "686d9lulpks8ebnfq0jpgooshg",
  region: "ap-south-1"
};
window.NOVA_STORE_CONFIG = config;

let products = [];
let category = "All";
let cart = [];
let idToken = sessionStorage.getItem("nova_id_token") || "";
let pendingEmail = "";

function money(value) {
  return "₹" + Number(value || 0).toLocaleString("en-IN");
}
function scrollToProducts() {
  document.getElementById("shop").scrollIntoView({behavior:"smooth"});
}
function showStatus(message) {
  document.getElementById("authStatus").textContent = message;
}
function showToast(message) {
  alert(message);
}
function openAuth() {
  document.getElementById("authModal").classList.add("show");
  showStatus(idToken ? "You are signed in." : "");
}
function closeAuth() {
  document.getElementById("authModal").classList.remove("show");
}
function cognito(target, body) {
  return fetch("https://cognito-idp." + config.region + ".amazonaws.com/", {
    method:"POST",
    headers:{
      "Content-Type":"application/x-amz-json-1.1",
      "X-Amz-Target":"AWSCognitoIdentityProviderService." + target
    },
    body:JSON.stringify(body)
  }).then(async response => {
    const data = await response.json();
    if (!response.ok) throw new Error(data.message || "Authentication failed");
    return data;
  });
}
async function signUp() {
  const email = document.getElementById("authEmail").value.trim();
  const password = document.getElementById("authPassword").value;
  if (!email || !password) return showStatus("Enter your email and password.");
  try {
    await cognito("SignUp", {
      ClientId:config.clientId,
      Username:email,
      Password:password,
      UserAttributes:[{Name:"email",Value:email}]
    });
    pendingEmail = email;
    document.getElementById("authForm").classList.add("hidden");
    document.getElementById("confirmForm").classList.remove("hidden");
    showStatus("Check your email for the verification code.");
  } catch(error) { showStatus(error.message); }
}
async function confirmSignUp() {
  try {
    await cognito("ConfirmSignUp", {
      ClientId:config.clientId,
      Username:pendingEmail,
      ConfirmationCode:document.getElementById("confirmCode").value.trim()
    });
    document.getElementById("confirmForm").classList.add("hidden");
    document.getElementById("authForm").classList.remove("hidden");
    showStatus("Email verified. You can now sign in.");
  } catch(error) { showStatus(error.message); }
}
async function signIn() {
  const email = document.getElementById("authEmail").value.trim();
  const password = document.getElementById("authPassword").value;
  try {
    const result = await cognito("InitiateAuth", {
      AuthFlow:"USER_PASSWORD_AUTH",
      ClientId:config.clientId,
      AuthParameters:{USERNAME:email,PASSWORD:password}
    });
    idToken = result.AuthenticationResult.IdToken;
    sessionStorage.setItem("nova_id_token",idToken);
    showStatus("Signed in successfully.");
    closeAuth();
    loadCart();
  } catch(error) { showStatus(error.message); }
}
function signOut() {
  idToken = "";
  cart = [];
  sessionStorage.removeItem("nova_id_token");
  updateCartCount();
  renderCart();
  showStatus("You have signed out.");
}
async function api(path, method, body) {
  const headers = {"Content-Type":"application/json"};
  if (idToken) headers.Authorization = "Bearer " + idToken;
  const response = await fetch(config.apiUrl + path, {
    method:method || "GET",
    headers:headers,
    body:body ? JSON.stringify(body) : undefined
  });
  const data = await response.json();
  if (!response.ok) throw new Error(data.message || "Request failed");
  return data;
}
async function loadProducts() {
  try {
    const data = await api("/products");
    products = data.items || [];
    renderCategories();
    renderProducts();
  } catch(error) {
    document.getElementById("products").innerHTML =
      '<div class="empty">Unable to load products. Please try again later.</div>';
  }
}
function renderCategories() {
  const names = ["All"].concat([...new Set(products.map(p=>p.category || "Other"))]);
  document.getElementById("categories").innerHTML = names.map(name =>
    '<button class="category '+(category===name?'active':'')+'" onclick="setCategory('+JSON.stringify(name)+')">'+escapeHtml(name)+'</button>'
  ).join("");
}
function setCategory(name) {
  category = name;
  renderCategories();
  renderProducts();
}
function escapeHtml(value) {
  return String(value ?? "").replace(/[&<>"']/g, char => ({
    "&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"
  })[char]);
}
function renderProducts() {
  const search = document.getElementById("search").value.toLowerCase();
  const filtered = products.filter(p =>
    (category==="All" || (p.category || "Other")===category) &&
    (String(p.name || "").toLowerCase().includes(search) ||
     String(p.description || "").toLowerCase().includes(search))
  );
  document.getElementById("products").innerHTML = filtered.length ? filtered.map(p =>
    '<article class="product"><div class="product-image">'+
    (p.image_url ? '<img src="'+escapeHtml(p.image_url)+'" alt="'+escapeHtml(p.name)+'" onerror="this.style.display=\'none\'">' :
    '<div class="product-placeholder">✦</div>')+
    '</div><div class="product-info"><small class="eyebrow">'+escapeHtml(p.category || "Nova")+'</small>'+
    '<h3>'+escapeHtml(p.name || "Product")+'</h3>'+
    '<p>'+escapeHtml(p.description || "Discover this product from Nova Store.")+'</p>'+
    '<div class="product-bottom"><span class="price">'+money(p.price)+'</span>'+
    '<button class="add" onclick="addToCart('+JSON.stringify(p.product_id)+')">Add to cart</button></div></div></article>'
  ).join("") : '<div class="empty">No products found.</div>';
}
function updateCartCount() {
  document.getElementById("cartCount").textContent =
    cart.reduce((sum,item)=>sum+item.quantity,0);
}

async function addToCart(productId) {
  const product = products.find(p => p.product_id === productId);
  if (!product) return;

  if (!idToken) {
    showToast("Please log in before adding products to your cart.");
    openAuth();
    return;
  }

  const existing = cart.find(item => item.product_id === productId);
  const quantity = existing ? Math.min(99, existing.quantity + 1) : 1;

  try {
    await api("/cart", "POST", {
      product_id: productId,
      quantity: quantity
    });

    await loadCart();
    showToast("Added to cart successfully.");
  } catch (error) {
    showToast(error.message || "Unable to add product to cart.");
  }
}

function renderCart() {
  const container = document.getElementById("cartItems");
  if (!cart.length) {
    container.innerHTML = '<div class="empty">Your cart is empty.</div>';
  } else {
    container.innerHTML = cart.map(item => {
      const product = products.find(p=>p.product_id===item.product_id) || {};
      return '<div class="cart-row"><div><strong>'+escapeHtml(product.name || item.product_id)+'</strong>'+
      '<small>'+money(product.price)+' each</small>'+
      '<button onclick="changeQuantity('+JSON.stringify(item.product_id)+',-1)">−</button> '+
      item.quantity+' <button onclick="changeQuantity('+JSON.stringify(item.product_id)+',1)">+</button></div>'+
      '<div><strong>'+money(Number(product.price || 0)*item.quantity)+'</strong>'+
      '<button onclick="removeItem('+JSON.stringify(item.product_id)+')">Remove</button></div></div>';
    }).join("");
  }
  const total = cart.reduce((sum,item)=>{
    const p=products.find(x=>x.product_id===item.product_id);
    return sum+Number(p?.price || 0)*item.quantity;
  },0);
  document.getElementById("cartTotal").textContent = money(total);
}

async function changeQuantity(id, amount) {
  const item = cart.find(x => x.product_id === id);
  if (!item) return;

  const quantity = Math.max(1, Math.min(99, item.quantity + amount));

  try {
    await api("/cart", "POST", {
      product_id: id,
      quantity: quantity
    });

    await loadCart();
  } catch (error) {
    showToast(error.message || "Unable to update cart.");
  }
}

async function removeItem(id) {
  try {
    await api("/cart", "DELETE", {
      product_id: id
    });

    await loadCart();
    showToast("Product removed from cart.");
  } catch (error) {
    showToast(error.message || "Unable to remove product.");
  }
}
function openCart() {
  document.getElementById("cartOverlay").classList.add("show");
  renderCart();
}
function closeCart() {
  document.getElementById("cartOverlay").classList.remove("show");
}
async function loadCart() {
  if (!idToken) return;
  try {
    const data=await api("/cart");
    cart=data.items || [];
    updateCartCount();renderCart();
  } catch(error) { console.error(error); }
}

async function checkout() {
  if (!idToken) {
    closeCart();
    openAuth();
    showStatus("Sign in before placing an order.");
    return;
  }

  if (!cart.length) return;

  const orderItems = cart.map(item => ({
    product_id: item.product_id,
    quantity: item.quantity
  }));

  try {
    const result = await api("/orders", "POST", {
      items: orderItems
    });

    // The order has been accepted. Now clear the server cart.
    try {
      await Promise.all(
        orderItems.map(item =>
          api("/cart", "DELETE", {
            product_id: item.product_id
          })
        )
      );

      cart = [];
      updateCartCount();
      renderCart();
    } catch (cleanupError) {
      await loadCart();
      alert(
        "Your order was accepted! Order ID: " +
        result.order_id +
        ". Please check your cart because some items may remain."
      );
      closeCart();
      showOrders();
      return;
    }

    closeCart();

    alert(
      "Your demo order was accepted! Order ID: " +
      result.order_id
    );

    showOrders();

  } catch (error) {
    alert(error.message || "Unable to place your order.");
  }
}
async function showOrders() {
  const section=document.getElementById("ordersSection");
  section.classList.remove("hidden");
  section.scrollIntoView({behavior:"smooth"});
  const list=document.getElementById("ordersList");
  if (!idToken) {list.textContent="Please sign in to view your orders.";return;}
  list.textContent="Loading orders...";
  try {
    const data=await api("/orders");
    const items=data.items || [];
    list.innerHTML=items.length ? items.map(order =>
      '<div class="order-card"><strong>Order '+escapeHtml(order.order_id)+'</strong>'+
      '<p>Status: '+escapeHtml(order.status)+'</p><p>Total: '+money(order.total)+'</p>'+
      '<small>'+escapeHtml(order.created_at || "")+'</small></div>'
    ).join("") : "No orders yet.";
  } catch(error) {list.textContent=error.message;}
}
loadProducts();
if (idToken) loadCart();
