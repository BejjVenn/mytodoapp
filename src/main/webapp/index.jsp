<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Simple To-Do List</title>
  <style>
    :root{
      --bg:#0f1724; --card:#0b1220; --muted:#9aa4b2; --accent:#7c5cff; --success:#22c55e;
      --danger:#ef4444; --glass: rgba(255,255,255,0.03);
      font-family: system-ui, -apple-system, "Segoe UI", Roboto, "Helvetica Neue", Arial;
    }
    *{box-sizing:border-box}
    html,body{height:100%}
    body{
      margin:0; background:linear-gradient(180deg,#071028 0%,var(--bg) 100%);
      color:#e6eef8; display:flex; align-items:center; justify-content:center; padding:28px;
    }
    .app{
      width:min(720px,96vw); background:linear-gradient(180deg,var(--card),#061122 120%);
      border-radius:14px; padding:20px; box-shadow:0 8px 30px rgba(2,6,23,0.6);
      backdrop-filter:blur(6px);
    }
    header{display:flex;align-items:center;gap:12px;margin-bottom:14px}
    h1{font-size:20px;margin:0}
    p.lead{margin:0;color:var(--muted);font-size:13px}
    .controls{display:flex;gap:10px;align-items:center;margin:14px 0}
    .input-wrap{flex:1;display:flex;gap:8px}
    input[type="text"]{
      width:100%; padding:10px 12px;border-radius:10px;border:1px solid transparent;
      background:var(--glass); color:inherit; outline:none; font-size:15px;
    }
    button{
      background:var(--accent); color:#fff; border:0;padding:10px 12px;border-radius:10px;
      cursor:pointer;font-weight:600;
    }
    button.ghost{background:transparent;border:1px solid rgba(255,255,255,0.06);color:var(--muted);font-weight:500}
    .toolbar{display:flex;gap:8px;align-items:center}
    .filters{display:flex;gap:6px;background:transparent;padding:6px;border-radius:8px}
    .filter-btn{padding:8px 10px;border-radius:8px;border:0;background:transparent;color:var(--muted);cursor:pointer}
    .filter-btn.active{background:rgba(255,255,255,0.04);color:#fff}
    .search{min-width:160px}
    .stats{display:flex;gap:12px;align-items:center;color:var(--muted);font-size:13px;margin-top:8px}
    ul.list{list-style:none;padding:0;margin:16px 0;max-height:420px;overflow:auto}
    li.item{
      display:flex;align-items:center;gap:10px;padding:10px;border-radius:10px;margin-bottom:8px;
      background:linear-gradient(90deg,rgba(255,255,255,0.01),transparent);
    }
    li.item .title{flex:1;word-break:break-word}
    li.item.completed .title{text-decoration:line-through;color:var(--muted)}
    input[type="checkbox"]{width:18px;height:18px}
    .actions{display:flex;gap:8px;align-items:center}
    .icon-btn{background:transparent;border:0;color:var(--muted);cursor:pointer;padding:6px;border-radius:8px}
    .icon-btn:hover{color:#fff;background:rgba(255,255,255,0.02)}
    .empty{padding:30px;text-align:center;color:var(--muted);border-radius:8px;background:rgba(255,255,255,0.01)}
    footer{display:flex;justify-content:space-between;align-items:center;gap:12px;margin-top:8px;flex-wrap:wrap}
    small.hint{color:var(--muted)}
    @media (max-width:520px){
      .controls{flex-direction:column;align-items:stretch}
      .toolbar{justify-content:space-between}
    }
  </style>
</head>
<body>
  <main class="app" aria-label="To-do app">
    <header>
      <div>
        <h1>To-Do List</h1>
        <p class="lead">Add tasks, mark complete, edit, and keep them saved in the browser.</p>
      </div>
    </header>

    <section class="controls" aria-label="Add task">
      <div class="input-wrap">
        <input id="newTask" type="text" placeholder="Add a new task and press Enter or click Add" aria-label="New task">
        <button id="addBtn" title="Add task">Add</button>
      </div>

      <div class="toolbar">
        <div class="filters" role="tablist" aria-label="Filters">
          <button class="filter-btn active" data-filter="all">All</button>
          <button class="filter-btn" data-filter="active">Active</button>
          <button class="filter-btn" data-filter="completed">Completed</button>
        </div>
        <input id="search" class="search" type="text" placeholder="Search" aria-label="Search tasks">
        <button id="clearCompleted" class="ghost" title="Clear completed">Clear completed</button>
      </div>
    </section>

    <section>
      <ul id="list" class="list" aria-live="polite"></ul>
      <div id="empty" class="empty" hidden>No tasks yet — add one to get started.</div>
    </section>

    <footer>
      <div class="stats" id="stats">
        <span id="leftCount">0</span> tasks left
      </div>
      <div>
        <small class="hint">Saved locally • Double-click a task to edit</small>
      </div>
    </footer>
  </main>

  <script>
    (function(){
      const STORAGE_KEY = 'vennela_todo_v1';
      const listEl = document.getElementById('list');
      const newTaskInput = document.getElementById('newTask');
      const addBtn = document.getElementById('addBtn');
      const emptyEl = document.getElementById('empty');
      const leftCountEl = document.getElementById('leftCount');
      const filterBtns = Array.from(document.querySelectorAll('.filter-btn'));
      const searchInput = document.getElementById('search');
      const clearCompletedBtn = document.getElementById('clearCompleted');

      let tasks = load();
      let filter = 'all';
      let search = '';

      function save(){ localStorage.setItem(STORAGE_KEY, JSON.stringify(tasks)); }

      function load(){
        try{
          const raw = localStorage.getItem(STORAGE_KEY);
          return raw ? JSON.parse(raw) : [];
        }catch(e){
          console.error('Load error', e);
          return [];
        }
      }

      function uid(){ return Date.now().toString(36) + Math.random().toString(36).slice(2,7); }

      function render(){
        listEl.innerHTML = '';
        const filtered = tasks
          .filter(t => {
            if(filter==='active') return !t.done;
            if(filter==='completed') return t.done;
            return true;
          })
          .filter(t => t.title.toLowerCase().includes(search.toLowerCase()));

        if(filtered.length === 0){
          emptyEl.hidden = false;
        } else {
          emptyEl.hidden = true;
          for(const t of filtered){
            const li = document.createElement('li');
            li.className = 'item' + (t.done ? ' completed' : '');
            li.dataset.id = t.id;
            li.innerHTML = `
              <input type="checkbox" class="chk" ${t.done ? 'checked' : ''} aria-label="Mark task done">
              <div class="title" contenteditable="false" role="textbox" aria-label="Task title">${escapeHtml(t.title)}</div>
              <div class="actions">
                <button class="icon-btn edit" title="Edit">✏️</button>
                <button class="icon-btn delete" title="Delete">🗑️</button>
              </div>`;
            listEl.appendChild(li);
          }
        }
        updateStats();
      }

      function updateStats(){
        const left = tasks.filter(t => !t.done).length;
        leftCountEl.textContent = left;
        save();
      }

      function addTask(title){
        title = (title||'').trim();
        if(!title) return;
        tasks.unshift({ id: uid(), title, done:false, created: Date.now() });
        newTaskInput.value = '';
        render();
      }

      // Event handlers
      addBtn.addEventListener('click', ()=> addTask(newTaskInput.value));
      newTaskInput.addEventListener('keydown', e => {
        if(e.key === 'Enter') addTask(newTaskInput.value);
      });

      listEl.addEventListener('click', e => {
        const li = e.target.closest('li.item');
        if(!li) return;
        const id = li.dataset.id;
        if(e.target.matches('.chk')){
          const t = tasks.find(x=>x.id===id); if(!t) return;
          t.done = e.target.checked;
          render();
        } else if(e.target.matches('.delete')){
          tasks = tasks.filter(x=>x.id !== id);
          render();
        } else if(e.target.matches('.edit')){
          enableEdit(li, id);
        }
      });

      // double click to edit
      listEl.addEventListener('dblclick', e => {
        const li = e.target.closest('li.item');
        if(!li) return;
        const id = li.dataset.id;
        enableEdit(li, id);
      });

      function enableEdit(li, id){
        const titleEl = li.querySelector('.title');
        titleEl.contentEditable = 'true';
        titleEl.focus();
        // place cursor at end
        document.execCommand('selectAll', false, null);
        document.getSelection().collapseToEnd();

        function finish(editSave){
          titleEl.contentEditable = 'false';
          titleEl.removeEventListener('blur', onBlur);
          titleEl.removeEventListener('keydown', onKey);
          if(editSave){
            const txt = titleEl.textContent.trim();
            if(!txt){
              tasks = tasks.filter(x=>x.id !== id);
            } else {
              const t = tasks.find(x=>x.id===id);
              if(t) t.title = txt;
            }
          } else {
            // restore original from tasks (in case canceled)
            const t = tasks.find(x=>x.id===id);
            if(t) titleEl.textContent = t ? t.title : titleEl.textContent;
          }
          render();
        }
        function onBlur(){ finish(true); }
        function onKey(e){
          if(e.key === 'Escape'){ finish(false); }
          if(e.key === 'Enter'){ e.preventDefault(); finish(true); }
        }
        titleEl.addEventListener('blur', onBlur);
        titleEl.addEventListener('keydown', onKey);
      }

      // filters
      filterBtns.forEach(b=>{
        b.addEventListener('click', ()=>{
          filterBtns.forEach(x=>x.classList.remove('active'));
          b.classList.add('active');
          filter = b.dataset.filter;
          render();
        });
      });

      // search
      searchInput.addEventListener('input', e => {
        search = e.target.value;
        render();
      });

      // clear completed
      clearCompletedBtn.addEventListener('click', ()=>{
        const any = tasks.some(t=>t.done);
        if(!any) return;
        if(!confirm('Remove all completed tasks?')) return;
        tasks = tasks.filter(t=>!t.done);
        render();
      });

      // helper: escape HTML to avoid injection
      function escapeHtml(str){
        return String(str)
          .replaceAll('&','&amp;')
          .replaceAll('<','&lt;')
          .replaceAll('>','&gt;');
      }

      // keyboard shortcut: "/" focus search, "n" focus new task
      window.addEventListener('keydown', e=>{
        if(e.target.tagName === 'INPUT' || e.target.isContentEditable) return;
        if(e.key === '/') { e.preventDefault(); searchInput.focus(); }
        if(e.key.toLowerCase() === 'n') { newTaskInput.focus(); }
      });

      // seed render
      render();

      // Expose for debugging (optional)
      window._todo = { get: ()=>tasks, save, load };
    })();
  </script>
</body>
</html>
